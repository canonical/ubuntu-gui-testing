*** Settings ***
Documentation       Enroll an RSA-2048 signed UEFI SysPrep application in ubuntu-seed and db,
...                 verify Repair surfaces sys-prep-applications-present and completes after proceed.

Resource            ${CURDIR}/../desktop-security-center.resource
Resource            ${CURDIR}/../resources/fde-efi.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Enroll Signed SysPrep Application And Boot With Recovery Key
    [Documentation]    Build and sign a minimal EFI application, register SysPrep#### and replace TPM
    Create Minimal EFI Image    application    ${EFI_WORK_DIR}/unsigned.efi
    ${signed}    ${certificate}=    Sign EFI Image
    ...    ${EFI_WORK_DIR}/unsigned.efi    2048    UGT SysPrep Test CA
    Configure Pre-OS EFI Program On Clone
    ...    ${signed}    /EFI/sysprep/sysprep.efi    UGT SysPrep Application    --sysprep
    ...    --add-db    ${DB_OWNER_GUID}    ${certificate}
    Replace VM TPM
    Start VM And Unlock With Recovery Key

Verify SysPrep Issue And Complete Repair
    [Documentation]    Confirm sys-prep-applications-present is surfaced, accept proceed and repair
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    sys-prep-applications-present    proceed
    Proceed Past Repair Issue    software running at startup    New recovery key
    Finish Repair And Verify Key Rotation    ${baseline}

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot with SysPrep active unlocks unattended
    Cold Reboot Repaired VM
