*** Settings ***
Documentation       Enroll a pre-OS UEFI driver signed with weak RSA-1024 in ubuntu-seed and db,
...                 verify Repair surfaces weak-secure-boot-algorithms-detected and completes after proceed.

Resource            ${CURDIR}/../desktop-security-center.resource
Resource            ${CURDIR}/../resources/fde-efi.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Enroll RSA-1024 Signed Pre-OS Driver And Boot With Recovery Key
    [Documentation]    Build and RSA-1024 sign a minimal EFI driver, register Driver#### and replace TPM
    Create Minimal EFI Image    driver    ${EFI_WORK_DIR}/unsigned.efi
    ${signed}    ${certificate}=    Sign EFI Image
    ...    ${EFI_WORK_DIR}/unsigned.efi    1024    UGT Weak RSA-1024 CA
    Configure Pre-OS EFI Program On Clone
    ...    ${signed}    /EFI/ugt/weak.efi    UGT Weak Signed Driver    --driver
    ...    --add-db    ${DB_OWNER_GUID}    ${certificate}
    Replace VM TPM
    Start VM And Unlock With Recovery Key

Verify Weak Secure Boot Issue And Complete Repair
    [Documentation]    Confirm weak-secure-boot-algorithms-detected is surfaced, accept proceed and repair
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    weak-secure-boot-algorithms-detected    proceed
    Proceed Past Repair Issue    outdated or use weak protection    New recovery key
    Finish Repair And Verify Key Rotation    ${baseline}

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot with the RSA-1024 driver active unlocks unattended
    Cold Reboot Repaired VM
