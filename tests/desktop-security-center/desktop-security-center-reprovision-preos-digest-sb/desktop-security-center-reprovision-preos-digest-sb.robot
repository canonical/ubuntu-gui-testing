*** Settings ***
Documentation       Enroll an unsigned pre-OS UEFI driver authorized by SHA-256 digest in db,
...                 verify Repair surfaces pre-os-secure-boot-auth-by-enrolled-digests and completes.

Resource            ${CURDIR}/../desktop-security-center.resource
Resource            ${CURDIR}/../resources/fde-efi.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Enroll Digest-Authorized Pre-OS Driver And Boot With Recovery Key
    [Documentation]    Build an unsigned minimal EFI driver, enroll its Authenticode digest in db and replace TPM
    Create Minimal EFI Image    driver    ${EFI_WORK_DIR}/digest.efi
    ${digest}=    Get Authenticode Digest    ${EFI_WORK_DIR}/digest.efi
    Configure Pre-OS EFI Program On Clone
    ...    ${EFI_WORK_DIR}/digest.efi    /EFI/ugt/digest.efi    UGT Pre-OS Digest Driver    --driver
    ...    --add-db-hash    ${DB_OWNER_GUID}    ${digest}
    Replace VM TPM
    Start VM And Unlock With Recovery Key

Verify Pre-OS Digest Issue And Complete Repair
    [Documentation]    Confirm pre-os-secure-boot-auth-by-enrolled-digests is surfaced, accept proceed and repair
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    pre-os-secure-boot-auth-by-enrolled-digests    proceed
    Proceed Past Repair Issue    manual allowlist    New recovery key
    Finish Repair And Verify Key Rotation    ${baseline}

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot with the digest-authorized driver active unlocks unattended
    Cold Reboot Repaired VM
