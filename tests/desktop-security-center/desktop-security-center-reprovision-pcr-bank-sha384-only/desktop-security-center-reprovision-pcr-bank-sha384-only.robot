*** Settings ***
Documentation       Configure swtpm with only the SHA-384 PCR bank active and verify Repair
...                 reseals against SHA-384 and unlocks unattended on cold reboot.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Configure SHA384-Only TPM Bank And Boot With Recovery Key
    [Documentation]    Restrict active_pcr_banks to SHA-384 via virt-xml and unlock boot with recovery key
    Force Off VM
    Replace VM TPM
    Edit VM Hardware    --edit    --tpm    backend.active_pcr_banks.sha256=off,backend.active_pcr_banks.sha384=on
    Start VM And Unlock With Recovery Key

Repair Disk Encryption Against SHA384 Bank
    [Documentation]    Complete Repair with SHA-384 active and verify LUKS2 key rotation
    Assert Storage Encrypted State    recovery    not-attempted    require-reprovision
    Complete Standard Repair

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot unlocks unattended via the SHA-384 TPM profile
    Cold Reboot Repaired VM
