*** Settings ***
Documentation       Arm an immediate reset when snapd writes /var/lib/snapd/save/preinstall mid-repair,
...                 verify rollback restores the original recovery key and rejects the interrupted key, then retry.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${INTERRUPTED_KEY_PATH}     /home/ubuntu/interrupted-recovery-key.txt
${PREINSTALL_STAGE_FILE}    /var/lib/snapd/save/preinstall


*** Test Cases ***
Replace Host TPM And Unlock With Recovery Key
    [Documentation]    Replace swtpm, unlock boot with recovery key and log in
    Replace Host TPM And Unlock With Recovery Key

Cut Power Mid-Repair And Verify Rollback
    [Documentation]    Reset the guest when /var/lib/snapd/save/preinstall is written and prove keyslot rollback
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Save New Recovery Key    ${INTERRUPTED_KEY_PATH}
    Wait For Guest Shell
    ${armed_boot_id}=    Arm Guest Power Cut When File Is Written    ${PREINSTALL_STAGE_FILE}
    SSHLibrary.Close All Connections
    Confirm Repair
    Boot With Recovery Key
    Wait For New Guest Boot    ${armed_boot_id}
    Log In To Desktop
    Confirm Repair Rollback Preserves Original Key
    ...    ${baseline}    missing reprovision context    ${INTERRUPTED_KEY_PATH}

Retry Repair To Completion And Cold Reboot
    [Documentation]    Run Repair again cleanly and verify key rotation and unattended cold boot
    Complete Standard Repair
    Cold Reboot Repaired VM
