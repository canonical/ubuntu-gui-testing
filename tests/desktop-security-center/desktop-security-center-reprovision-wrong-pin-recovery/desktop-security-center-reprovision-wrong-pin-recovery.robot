*** Settings ***
Documentation       Enroll a PIN, enter a wrong PIN at boot followed by the recovery key,
...                 and verify Security Center offers and completes full Repair.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${TEST_PIN}     248613
${WRONG_PIN}    000000


*** Test Cases ***
Enroll PIN And Unlock Via Recovery Key After Wrong PIN
    [Documentation]    Enroll a PIN, reboot, fail PIN entry once and unlock with the recovery key
    Enroll Guest Auth    pin    ${TEST_PIN}
    Reboot Guest
    Boot With Wrong PIN Then Recovery Key    ${WRONG_PIN}
    Log In To Desktop

Verify Incorrect User Auth Recommendation
    [Documentation]    Confirm snapd recommends require-reprovision after wrong PIN recovery boot
    Assert Storage Encrypted Has Recommendation    recovery    not-attempted    require-reprovision

Repair Disk Encryption After Wrong PIN Recovery
    [Documentation]    Complete Repair acknowledging PIN removal and verify key rotation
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
