*** Settings ***
Documentation       Build, sign and enroll pre-OS EFI applications and drivers on a disposable clone.

Library             OperatingSystem
Resource            ${CURDIR}/../common/guest-shell.resource
Resource            ${CURDIR}/../common/libvirt.resource


*** Variables ***
${EFI_WORK_DIR}             ${OUTPUT DIR}${/}fde-efi
${DB_OWNER_GUID}            c0fe7e57-0000-4000-8000-0000000000d6
${DBX_DUMMY_HASH}           0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20
# PE Subsystem values as one hex digit, matching pe-dumpinfo output.
&{EFI_SUBSYSTEMS}           application=A    driver=B
# Only system Python has python3-virt-firmware installed for Authenticode hashing.
${AUTHENTICODE_SCRIPT}      import sys, pefile; from virt.peutils.pesign import pe_authenticode_hash;
...                         print(pe_authenticode_hash(pefile.PE(sys.argv[1])).hex())


*** Keywords ***
Create Minimal EFI Image
    [Documentation]    Write a 1 KiB PE32+ image whose entry point returns EFI_SUCCESS.
    ...    Kind is application (subsystem 10) or driver (subsystem 11, boot service driver).
    [Arguments]    ${kind}    ${path}
    OperatingSystem.Create Directory    ${EFI_WORK_DIR}
    VAR    ${hex}
    ...    4d5a ${{'00' * 58}} 40000000    # DOS header: "MZ", PE header at 0x40
    ...    50450000 6486 0100 ${{'00' * 12}} f000 2200    # COFF header: x86-64, 1 section, 240-byte optional header
    ...    0b02 0000 00020000 ${{'00' * 8}}    # PE32+, 0x200 bytes of code
    ...    00100000 00100000 0000100000000000    # entry point and code at RVA 0x1000, image base 0x100000
    ...    00100000 00020000 ${{'00' * 16}}    # section alignment 0x1000, file alignment 0x200, no versions
    ...    00200000 00020000 00000000    # image size 0x2000, headers 0x200, no checksum
    ...    0${EFI_SUBSYSTEMS}[${kind}]00 0000 ${{'00' * 32}}    # subsystem, no DLL flags, no stack or heap sizes
    ...    00000000 10000000 ${{'00' * 128}}    # 16 data directories, all empty
    ...    2e74657874000000 03000000 00100000 00020000 00020000    # .text: 3 bytes at RVA 0x1000, file offset 0x200
    ...    ${{'00' * 12}} 20000060    # no relocations; code, executable, readable
    ${headers}=    Convert To Bytes    ${hex}    hex
    ${code}=    Convert To Bytes    31c0c3    hex    # xor eax, eax; ret
    ${image}=    Evaluate    $headers.ljust(512, bytes(1)) + $code.ljust(512, bytes(1))
    OperatingSystem.Create Binary File    ${path}    ${image}
    ${dump}=    Run Host Command    pe-dumpinfo    ${path}
    Should Match Regexp    ${dump}    Subsystem:\\s+0x${EFI_SUBSYSTEMS}[${kind}]\\s

Get Authenticode Digest
    [Documentation]    Return the SHA-256 Authenticode digest of an EFI image.
    [Arguments]    ${path}
    ${digest}=    Run Host Command    /usr/bin/python3    -I    -c    ${AUTHENTICODE_SCRIPT}    ${path}
    RETURN    ${digest.strip()}

Sign EFI Image
    [Documentation]    Sign an EFI image with a fresh self-signed RSA CA and return signed path and certificate.
    [Arguments]    ${unsigned}    ${rsa_bits}    ${common_name}
    OperatingSystem.Create Directory    ${EFI_WORK_DIR}
    VAR    ${key}    ${EFI_WORK_DIR}${/}ca.key
    VAR    ${certificate}    ${EFI_WORK_DIR}${/}ca.crt
    VAR    ${signed}    ${EFI_WORK_DIR}${/}signed.efi
    Run Host Command    openssl    req    -x509    -newkey    rsa:${rsa_bits}    -sha256    -nodes
    ...    -days    3650    -subj    /CN=${common_name}    -keyout    ${key}    -out    ${certificate}
    Run Host Command    sbsign    --key    ${key}    --cert    ${certificate}    --output    ${signed}    ${unsigned}
    Run Host Command    sbverify    --cert    ${certificate}    ${signed}
    RETURN    ${signed}    ${certificate}
    [Teardown]    OperatingSystem.Remove File    ${key}

Configure Pre-OS EFI Program On Clone
    [Documentation]    Copy an EFI image into ubuntu-seed, register its efibootmgr entry, shut down and enroll db.
    [Arguments]    ${efi_file}    ${seed_path}    ${label}    ${efibootmgr_flag}    @{fw_vars_db_args}
    Wait For Guest Shell
    SSHLibrary.Put File    ${efi_file}    /tmp/ugt.efi
    ${install_args}=    Evaluate    shlex.join([$seed_path, $label, $efibootmgr_flag])    modules=shlex
    ${install_script}=    Catenate
    ...    set -eu;
    ...    seed=/run/mnt/ubuntu-seed;
    ...    device=$(readlink -e /dev/disk/by-label/ubuntu-seed);
    ...    mounted=$(findmnt -nro SOURCE --mountpoint "$seed");
    ...    [ "$(readlink -e "$mounted")" = "$device" ] || exit 1;
    ...    mkdir -p "$(dirname "$seed$1")"; cp /tmp/ugt.efi "$seed$1"; sync -f "$seed$1";
    ...    disk=/dev/$(lsblk -dno PKNAME "$device");
    ...    part=$(cat "/sys/class/block/$(basename "$device")/partition");
    ...    efibootmgr --create "$3" --disk "$disk" --part "$part" --loader "$1" --label "$2"
    Run In Guest As Root    sh -c '${install_script}' ugt-efi ${install_args}
    Shut Down VM Cleanly
    Edit VM Firmware Vars    @{fw_vars_db_args}
