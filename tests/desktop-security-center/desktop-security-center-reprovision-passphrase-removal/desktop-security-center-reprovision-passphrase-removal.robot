*** Settings ***
Documentation       Enroll a passphrase, replace the TPM, verify the Repair flow warns that
...                 the passphrase will be removed and confirm unattended boot afterwards.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${TEST_PASSPHRASE}      correct-horse-battery-staple


*** Test Cases ***
Enroll Passphrase And Replace Host TPM
    [Documentation]    Enroll a passphrase, replace swtpm and unlock boot with the recovery key
    Enroll Guest Auth    passphrase    ${TEST_PASSPHRASE}
    Shut Down VM Cleanly
    Replace VM TPM
    Start VM And Unlock With Recovery Key

Verify Pre-Repair Snapd State
    [Documentation]    Confirm passphrase auth is active before repair and reprovision is required
    Assert Guest Auth Mode    passphrase
    Assert Storage Encrypted State    recovery    not-attempted    require-reprovision

Repair Disk Encryption And Remove Passphrase
    [Documentation]    Acknowledge passphrase removal during Repair and verify auth mode resets to none
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Acknowledge Pin Or Passphrase Removal
    Finish Repair And Verify Key Rotation    ${baseline}
    Match Text    Add passphrase...    30
    Assert Guest Auth Mode    none

Cold Reboot Without Passphrase Or Recovery Key
    [Documentation]    Verify cold boot unlocks directly to login without asking for a passphrase
    Cold Reboot Repaired VM
