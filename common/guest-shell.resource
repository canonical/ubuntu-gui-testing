*** Settings ***
Documentation       Run commands in the guest over SSH, on its vsock CID or at DEVICE_IP.

Library             SSHLibrary


*** Variables ***
${CID}                  ${None}
${DEVICE_IP}            ${None}
${GUEST_USERNAME}       ubuntu
${GUEST_PASSWORD}       ubuntu


*** Keywords ***
Open Guest Shell
    [Documentation]    Log in to the guest over vsock when CID is set, otherwise over TCP at DEVICE_IP.
    # Full names: SSHLibrary.Login clashes with common.resource's Log In.
    # Close first: callers retry this with Wait Until Keyword Succeeds while the guest boots.
    Skip If    not $CID and not $DEVICE_IP    Requires a VM vsock CID or a DEVICE_IP.
    SSHLibrary.Close All Connections
    IF    not $CID
        SSHLibrary.Open Connection    ${DEVICE_IP}    timeout=60s
        SSHLibrary.Login    ${GUEST_USERNAME}    ${GUEST_PASSWORD}    keep_alive_interval=2s
        RETURN
    END
    SSHLibrary.Open Connection    localhost    timeout=60s
    SSHLibrary.Login    ${GUEST_USERNAME}    ${GUEST_PASSWORD}
    ...    keep_alive_interval=2s
    ...    proxy_cmd=/usr/bin/socat - VSOCK-CONNECT:${CID}:22

Wait For Guest Shell
    [Documentation]    Wait until the guest accepts SSH connections.
    Wait Until Keyword Succeeds    300s    5s    Open Guest Shell

Run In Guest
    [Documentation]    Run a shell command line as the SSH user; fail on non-zero exit, return stdout.
    [Arguments]    ${command}    ${timeout}=600s
    # </dev/null: SSHLibrary never closes stdin, so a command that reads input would wait for the timeout.
    ${stdout}    Run Bash In Guest    </dev/null    ${command}    ${timeout}
    RETURN    ${stdout}

Run In Guest As Root
    [Documentation]    Run a shell command line as root; fail on non-zero exit, return stdout.
    ...    Use only disposable test VM credentials: SSHLibrary logs the guest password as part of the command.
    [Arguments]    ${command}    ${timeout}=600s
    # Not sudo=True: SSHLibrary 3.8.0 sends two blank lines before the password (robotframework/SSHLibrary#412).
    ${password}    Evaluate    shlex.quote($GUEST_PASSWORD)    modules=shlex
    ${stdout}    Run Bash In Guest
    ...    printf '%s\\n' ${password} | sudo -k --stdin --prompt ''    ${command}    ${timeout}
    RETURN    ${stdout}

Run Bash In Guest
    [Documentation]    Run the command line in bash -c, started by the given prefix.
    [Tags]    robot:private
    [Arguments]    ${prefix}    ${command}    ${timeout}
    ${script}    Evaluate    shlex.quote('exec </dev/null; ' + $command)    modules=shlex
    ${stdout}    ${stderr}    ${rc}    SSHLibrary.Execute Command    ${prefix} bash -c ${script}
    ...    return_stderr=True    return_rc=True    timeout=${timeout}
    Should Be Equal As Integers    ${rc}    0    msg=${command} failed: ${stderr}
    RETURN    ${stdout}

Arm Guest Power Cut When File Is Written
    [Documentation]    Arm a guest reset for when the file is written; return the boot ID from before the reset.
    ...    The reset skips saving disk data. The guest checks every 20 ms for 10 minutes, so the reset comes a little late.
    [Arguments]    ${path}
    ${quoted_path}    Evaluate    shlex.quote($path)    modules=shlex
    ${stat_command}    Set Variable    stat -c "%i %y %z" -- "$0" 2>/dev/null
    ${watcher_script}    Catenate
    ...    until [ -f "$0" ] && current=$(${stat_command}) && [ "$current" != "$1" ]; do sleep 0.02; done;
    ...    echo b > /proc/sysrq-trigger
    ${arm_script}    Catenate
    ...    s=$(${stat_command});
    ...    cat /proc/sys/kernel/random/boot_id || exit 1;
    ...    setsid timeout 10m sh -c "$1" "$0" "$s" >/dev/null 2>&1 </dev/null &
    ${boot_id}    Run In Guest As Root    sh -c '${arm_script}' ${quoted_path} '${watcher_script}'
    RETURN    ${boot_id.strip()}
