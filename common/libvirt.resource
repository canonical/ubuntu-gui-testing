*** Settings ***
Documentation       Defaults and skip guard for tests that require a libvirt VM.
...                 The other keywords control the clone's power, hardware, NVRAM and swtpm state from the host.

Library             OperatingSystem
Library             Process
Resource            kvm.resource
Resource            ${CURDIR}/guest-shell.resource


*** Variables ***
${LIBVIRT_DOMAIN}       ${None}
${LIBVIRT_URI}          qemu:///session


*** Keywords ***
Require Libvirt VM
    [Documentation]    Skip when the run is not backed by a libvirt VM.
    Skip If    not $LIBVIRT_DOMAIN    Requires a libvirt VM.

Force Off VM
    [Documentation]    Power off the clone immediately from the host and wait until it is shut off.
    ${state}=    Get VM State
    IF    $state != 'shut off'
        Process.Run Process    virsh    -c    ${LIBVIRT_URI}    destroy    ${LIBVIRT_DOMAIN}
        ...    timeout=60s    on_timeout=kill
    END
    Wait Until Keyword Succeeds    30s    1s    VM Should Be Shut Off

Shut Down VM Cleanly
    [Documentation]    Power off the guest cleanly so disk and ESP writes flush before host edits.
    Require Libvirt VM
    Wait For Guest Shell
    Run In Guest As Root    nohup systemctl poweroff >/dev/null 2>&1 &
    SSHLibrary.Close All Connections
    ${stopped}=    Run Keyword And Return Status
    ...    Wait Until Keyword Succeeds    60s    1s    VM Should Be Shut Off
    IF    not ${stopped}
        Run Host Command    virsh    -c    ${LIBVIRT_URI}    shutdown    ${LIBVIRT_DOMAIN}
        Wait Until Keyword Succeeds    60s    1s    VM Should Be Shut Off
    END

Start VM And Reconnect Display
    [Documentation]    Start a shut-off clone and reconnect YARF's video input.
    VM Should Be Shut Off
    Run Host Command    virsh    -c    ${LIBVIRT_URI}    start    ${LIBVIRT_DOMAIN}
    Restart Video Input

Edit VM Hardware
    [Documentation]    Mutate the shut-off clone's persistent libvirt XML with virt-xml.
    [Arguments]    @{virt_xml_args}
    VM Should Be Shut Off
    Run Host Command
    ...    /usr/bin/python3
    ...    -I
    ...    /usr/bin/virt-xml
    ...    -c
    ...    ${LIBVIRT_URI}
    ...    ${LIBVIRT_DOMAIN}
    ...    @{virt_xml_args}

Edit VM Firmware Vars
    [Documentation]    Mutate the shut-off clone's UEFI NVRAM variables in place with virt-fw-vars.
    [Arguments]    @{fw_vars_args}
    VM Should Be Shut Off
    ${nvram_path}=    Run Host Command
    ...    virsh    -c    ${LIBVIRT_URI}    dumpxml    --inactive    --xpath    //os/nvram/text()    ${LIBVIRT_DOMAIN}
    Should Not Be Empty    ${nvram_path.strip()}    msg=No NVRAM path found in domain ${LIBVIRT_DOMAIN}
    Run Host Command    virt-fw-vars    --inplace    ${nvram_path.strip()}    @{fw_vars_args}

Replace VM TPM
    [Documentation]    Remove the shut-off clone's swtpm state so libvirt initializes a fresh TPM on start.
    VM Should Be Shut Off
    ${swtpm_dir}=    Get VM Swtpm Directory
    OperatingSystem.Remove Directory    ${swtpm_dir}    recursive=True

Get VM Swtpm Directory
    [Documentation]    Return the host swtpm state directory for the clone's libvirt UUID.
    Require Libvirt VM
    ${stdout}=    Run Host Command    virsh    -c    ${LIBVIRT_URI}    domuuid    ${LIBVIRT_DOMAIN}
    ${dom_uuid}=    Evaluate    str(uuid.UUID($stdout.strip()))    modules=uuid
    ${swtpm_dir}=    Evaluate
    ...    str((pathlib.Path('/var/lib/libvirt/swtpm') if $LIBVIRT_URI == 'qemu:///system' else pathlib.Path.home() / '.config/libvirt/qemu/swtpm') / $dom_uuid)
    ...    modules=pathlib
    RETURN    ${swtpm_dir}

Run Host Command
    [Documentation]    Run a host CLI command without a shell; fail on non-zero exit, return stdout.
    [Arguments]    @{command}
    ${result}=    Process.Run Process    @{command}    timeout=60s    on_timeout=kill
    Should Be Equal As Integers    ${result.rc}    0    msg=${command}[0] failed: ${result.stderr}
    RETURN    ${result.stdout}

Get VM State
    [Documentation]    Return the clone's libvirt domain state string.
    [Tags]    robot:private
    Require Libvirt VM
    ${stdout}=    Run Host Command    virsh    -c    ${LIBVIRT_URI}    domstate    ${LIBVIRT_DOMAIN}
    RETURN    ${stdout.strip()}

VM Should Be Shut Off
    [Documentation]    Fail unless the clone's libvirt domain state is shut off.
    [Tags]    robot:private
    ${state}=    Get VM State
    Should Be Equal    ${state}    shut off
