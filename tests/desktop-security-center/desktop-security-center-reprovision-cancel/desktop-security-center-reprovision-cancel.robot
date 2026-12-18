*** Settings ***
Documentation       Cancel out of the Repair dialog on the New recovery key step and verify
...                 the repair banner stays visible, no reprovision runs and the original key still works.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Replace Host TPM And Open Repair Dialog
    [Documentation]    Replace swtpm, unlock boot with recovery key and log in
    Replace Host TPM And Unlock With Recovery Key

Cancel Repair And Verify Machine Remains Unrepaired
    [Documentation]    Cancel at New recovery key and verify snapd state and recovery key are untouched
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Wait For Repair Text    New recovery key
    Cancel Repair Dialog
    Match Text    Disk encryption needs repair    30
    Assert Storage Encrypted State    recovery    not-attempted    require-reprovision
    Assert No Reprovision Change Since    ${baseline}
    Assert Recovery Key Valid
