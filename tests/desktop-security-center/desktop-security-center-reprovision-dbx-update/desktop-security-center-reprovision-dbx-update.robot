*** Settings ***
Documentation       Append a hash to UEFI dbx while the clone is stopped so PCR 7 changes,
...                 verify production VM auto-repair stops on running-in-vm and complete manual Repair.

Resource            ${CURDIR}/../desktop-security-center.resource
Resource            ${CURDIR}/../resources/fde-efi.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Update UEFI Dbx And Boot With Recovery Key
    [Documentation]    Shut down cleanly, enroll a new dbx SHA-256 hash and unlock with recovery key
    Shut Down VM Cleanly
    Edit VM Firmware Vars    --add-dbx-hash    ${DB_OWNER_GUID}    ${DBX_DUMMY_HASH}
    Start VM And Unlock With Recovery Key

Verify Failed Encryption Support Auto-Repair Result
    [Documentation]    Confirm production snapd reports failed-encryption-support and require-reprovision
    Assert Storage Encrypted State    recovery    failed-encryption-support    require-reprovision

Repair Disk Encryption After Dbx Update
    [Documentation]    Complete Repair and verify LUKS2 recovery key rotation
    Complete Standard Repair

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot unlocks unattended against the updated PCR 7 profile
    Cold Reboot Repaired VM
