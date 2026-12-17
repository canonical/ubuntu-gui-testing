*** Settings ***
Documentation       Run commands in the guest over SSH on its vsock CID.

Library             SSHLibrary


*** Variables ***
${CID}                  ${None}
${GUEST_USERNAME}       ubuntu
${GUEST_PASSWORD}       ubuntu


*** Keywords ***
Open Guest Shell
    [Documentation]    Log in to the guest over vsock.
    ...    Closes every open SSHLibrary connection first, including ones this keyword did not open.
    # Full names: SSHLibrary.Login clashes with common.resource's Log In.
    # Close first: callers retry this with Wait Until Keyword Succeeds while the guest boots.
    Skip If    not $CID    Requires a VM vsock CID.
    SSHLibrary.Close All Connections
    SSHLibrary.Open Connection    localhost    timeout=60s
    SSHLibrary.Login    ${GUEST_USERNAME}    ${GUEST_PASSWORD}
    ...    keep_alive_interval=2s
    ...    proxy_cmd=/usr/bin/socat - VSOCK-CONNECT:${CID}:22

Run In Guest
    [Documentation]    Run a shell command line as the SSH user; fail on non-zero exit, return stdout.
    ...    Trailing newlines are stripped from the returned stdout by SSHLibrary.
    [Arguments]    ${command}    ${timeout}=600s
    # </dev/null: SSHLibrary never closes stdin, so a command that reads input would wait for the timeout.
    ${stdout}    Run Bash In Guest    </dev/null    ${command}    ${timeout}
    RETURN    ${stdout}

Run In Guest As Root
    [Documentation]    Run a shell command line as root; fail on non-zero exit, return stdout.
    ...    Trailing newlines are stripped from the returned stdout by SSHLibrary.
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
    Should Be Equal As Integers    ${rc}    0
    ...    msg=${command} failed (rc=${rc})\nstdout: ${stdout}\nstderr: ${stderr}
    ...    values=False
    RETURN    ${stdout}
