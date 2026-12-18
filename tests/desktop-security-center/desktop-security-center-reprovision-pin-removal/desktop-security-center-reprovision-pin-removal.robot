*** Settings ***
Documentation       Enroll a PIN, replace the TPM, verify the Repair flow warns that
...                 the PIN will be removed and confirm unattended boot afterwards.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${TEST_PIN}     248613


*** Test Cases ***
Enroll PIN And Replace Host TPM
    [Documentation]    Enroll a PIN, replace swtpm and unlock boot with the recovery key
    Enroll Guest Auth    pin    ${TEST_PIN}
    Shut Down VM Cleanly
    Replace VM TPM
    Start VM And Unlock With Recovery Key

Verify Pre-Repair Snapd State
    [Documentation]    Confirm PIN auth is active before repair and auto-repair failed on VM check
    Assert Guest Auth Mode    pin
    Assert Storage Encrypted State    recovery    failed-encryption-support    require-reprovision

Repair Disk Encryption And Remove PIN
    [Documentation]    Acknowledge PIN removal during Repair and verify auth mode resets to none
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Acknowledge Pin Or Passphrase Removal
    Finish Repair And Verify Key Rotation    ${baseline}
    Match Text    Add PIN...    30
    Assert Guest Auth Mode    none

Cold Reboot Without PIN Or Recovery Key
    [Documentation]    Verify cold boot unlocks directly to login without asking for a PIN
    Cold Reboot Repaired VM
