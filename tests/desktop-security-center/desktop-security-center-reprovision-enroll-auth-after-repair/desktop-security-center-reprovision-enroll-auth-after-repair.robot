*** Settings ***
Documentation       Complete Repair on a replaced TPM, enroll a new PIN in Security Center
...                 and verify cold boot prompts for and unlocks with the new PIN.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${NEW_PIN}      369258


*** Test Cases ***
Replace Host TPM And Complete Repair
    [Documentation]    Replace swtpm, unlock with recovery key and complete Repair
    Replace Host TPM And Unlock With Recovery Key
    Complete Standard Repair

Enroll PIN In Security Center And Boot With PIN
    [Documentation]    Add a PIN on the repaired Disk encryption page and unlock cold boot with it
    Add PIN In Security Center    ${NEW_PIN}
    Assert Guest Auth Mode    pin
    Close Security Center
    Shut Down VM Cleanly
    Start VM And Reconnect Display
    Boot With PIN    ${NEW_PIN}
    Log In To Desktop
    Assert Storage Encrypted State    active    not-attempted
    Assert Guest Auth Mode    pin
    Assert Recovery Keys Rotated
