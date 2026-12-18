*** Settings ***
Documentation       Delete snapd's saved tpm-lockout-auth file, reboot unattended, and verify
...                 Repair surfaces require-reprovision and rolls back cleanly preserving keys and unattended boot.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${LOCKOUT_AUTH_PATH}            /var/lib/snapd/save/device/fde/tpm-lockout-auth
${MISSING_LOCKOUT_KEY_PATH}     /home/ubuntu/missing-lockout-attempt-key.txt


*** Test Cases ***
Remove Saved Lockout Auth And Reboot
    [Documentation]    Remove tpm-lockout-auth and reboot without a recovery key prompt
    ${boot_id}=    Get Guest Boot ID
    Wait For Guest Shell
    Run In Guest As Root    rm -f ${LOCKOUT_AUTH_PATH} && sync
    SSHLibrary.Close All Connections
    Reboot Guest
    Wait For New Guest Boot    ${boot_id}
    Log In To Desktop

Verify Missing Lockout Auth Rolls Back Reprovision Attempt
    [Documentation]    Attempt Repair with missing lockout auth and verify clean failure and preserved recovery key
    Assert Storage Encrypted State    active    not-attempted    require-reprovision
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Save New Recovery Key    ${MISSING_LOCKOUT_KEY_PATH}
    Confirm Repair
    Wait For Repair Text    Something went wrong
    Match Text    Disk encryption needs repair    30
    Confirm Repair Rollback Preserves Original Key
    ...    ${baseline}    lockout auth    ${MISSING_LOCKOUT_KEY_PATH}

Verify Cold Reboot Preserves Unattended Unlock
    [Documentation]    Confirm cold boot still unlocks unattended and preserves the original recovery key
    Close Security Center
    Shut Down VM Cleanly
    Start VM And Reconnect Display
    Log In To Desktop
    Assert Storage Encrypted State    active    not-attempted    require-reprovision
    Assert Recovery Key Valid
