*** Settings ***
Documentation       Wait past snapd's 5-minute generated recovery key expiration before clicking Repair,
...                 verify clean failure preserving the original key, then immediately retry and complete Repair.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${EXPIRED_KEY_PATH}     /home/ubuntu/expired-recovery-key.txt


*** Test Cases ***
Replace Host TPM And Unlock With Recovery Key
    [Documentation]    Replace swtpm, unlock boot with recovery key and log in
    Replace Host TPM And Unlock With Recovery Key

Expire Generated Recovery Key And Verify Rollback
    [Documentation]    Sleep 310s so the generated key expires and verify reprovision fails safely
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Save New Recovery Key    ${EXPIRED_KEY_PATH}
    BuiltIn.Sleep    310s
    Confirm Repair
    Wait For Repair Text    Something went wrong
    Match Text    Disk encryption needs repair    30
    Confirm Repair Rollback Preserves Original Key
    ...    ${baseline}    recovery key has expired    ${EXPIRED_KEY_PATH}

Retry Repair To Completion And Cold Reboot
    [Documentation]    Immediately retry Repair on the open page and verify key rotation and cold boot
    Complete Standard Repair    open_page=${False}
    Cold Reboot Repaired VM
