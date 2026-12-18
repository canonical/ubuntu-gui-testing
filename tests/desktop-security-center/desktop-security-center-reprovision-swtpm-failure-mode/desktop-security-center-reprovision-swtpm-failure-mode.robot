*** Settings ***
Documentation       Force swtpm into TPM 2.0 Failure Mode via read-only NVRAM backing + NV write,
...                 verify Repair surfaces tpm-device-failure, restore NVRAM permissions, restart and repair.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM
Suite Teardown      Restore Host Swtpm Permissions

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Put Swtpm Into Failure Mode On Replaced TPM
    [Documentation]    Boot on a replaced TPM, lock swtpm state read-only and trigger a persistent NV write
    Replace Host TPM And Unlock With Recovery Key
    Make Host Swtpm Read Only
    Wait For Guest Shell
    Run In Guest As Root
    ...    tpm2_createprimary -C o -c /tmp/ugt-prim.ctx && (tpm2_evictcontrol -C o -c /tmp/ugt-prim.ctx 0x81000077 || true)
    SSHLibrary.Close All Connections

Remediate TPM Device Failure Via Restart
    [Documentation]    Verify tpm-device-failure offers Restart, restore swtpm permissions and restart
    ${boot_id}=    Get Guest Boot ID
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    tpm-device-failure    reboot    contact-oem
    Wait For Repair Text    There is an issue with this computer's TPM.
    Open Solution    Solution 1: Restart
    Apply Solution    Continue
    Wait For Repair Text    Restart now
    Restore Host Swtpm Permissions
    Confirm Repair Power Action
    Boot With Recovery Key
    Wait For New Guest Boot    ${boot_id}
    Log In To Desktop

Complete Repair And Cold Reboot
    [Documentation]    Complete Repair after clearing swtpm Failure Mode and verify unattended cold boot
    Complete Standard Repair
    Cold Reboot Repaired VM


*** Keywords ***
Make Host Swtpm Read Only
    [Documentation]    Mark the running clone's swtpm state directory and files read-only on the host.
    ${swtpm_dir}=    Get VM Swtpm Directory
    ${perm_script}=    Catenate
    ...    import os, stat, sys;
    ...    d = os.path.join(sys.argv[1], "tpm2");
    ...    [os.chmod(os.path.join(d, f), stat.S_IRUSR) for f in os.listdir(d)];
    ...    os.chmod(d, stat.S_IRUSR | stat.S_IXUSR)
    Run Host Command    python3    -c    ${perm_script}    ${swtpm_dir}

Restore Host Swtpm Permissions
    [Documentation]    Restore owner write permissions on the clone's swtpm state directory and files.
    ${swtpm_dir}=    Get VM Swtpm Directory
    ${perm_script}=    Catenate
    ...    import os, stat, sys;
    ...    d = os.path.join(sys.argv[1], "tpm2");
    ...    os.path.isdir(d) and os.chmod(d, stat.S_IRWXU);
    ...    os.path.isdir(d) and [os.chmod(os.path.join(d, f), stat.S_IRUSR | stat.S_IWUSR) for f in os.listdir(d)]
    Run Host Command    python3    -c    ${perm_script}    ${swtpm_dir}
