*** Settings ***
Documentation       Enable SNAPPY_TESTING=1 on snapd, mutate UEFI dbx, boot with the recovery key
...                 and verify automatic boot-time resealing succeeds without manual Repair.

Resource            ${CURDIR}/../desktop-security-center.resource
Resource            ${CURDIR}/../resources/fde-efi.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Configure Snappy Testing And Mutate UEFI Dbx
    [Documentation]    Configure SNAPPY_TESTING=1 for snapd, enroll a dbx hash and unlock with recovery key
    Wait For Guest Shell
    Run In Guest As Root
    ...    mkdir -p /etc/systemd/system/snapd.service.d && printf '[Service]\nEnvironment=SNAPPY_TESTING=1\n' >/etc/systemd/system/snapd.service.d/testing.conf && systemctl daemon-reload
    Shut Down VM Cleanly
    Edit VM Firmware Vars    --add-dbx-hash    ${DB_OWNER_GUID}    ${DBX_DUMMY_HASH}
    Start VM And Unlock With Recovery Key

Verify Automatic Repair Succeeded Without Banner
    [Documentation]    Confirm auto-repair-result is success with no repair recommendation or banner
    Assert Storage Encrypted State    recovery    success
    Open Disk Encryption Page
    Wait For Repair Completed

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot unlocks unattended via the auto-repaired TPM keyslots
    Cold Reboot Repaired VM
