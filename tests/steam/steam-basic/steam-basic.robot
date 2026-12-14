*** Settings ***
Documentation       Smoke tests for the Steam snap and its bundled graphics and system-report tools.
Resource            ../steam.resource

Suite Setup         Prepare Steam Tool Tests
Test Teardown       Sleep    2 seconds


*** Test Cases ***
Verify Steam Snap Installation
    [Documentation]    Confirm that snap info reports Steam as installed, not just available in the store.
    Verify Steam Snap In Terminal

Run Steam GLX Gears
    [Documentation]    Check that GLX Gears opens and renders frames before the expected timeout.
    Start Steam Tool In Terminal    glxgears    Gears    "$SNAP/bin/glxgears"    timeout=20
    ${shown}    Run Keyword And Return Status    Match Text    regex:(?im)^glxgears$    20
    Verify Steam Tool Exit Status    Gears    124
    Should Be True    ${shown}    The GLX Gears window did not appear.
    Match Text    regex:(?im)^[1-9][0-9]* +frames +in +.*FPS$    10

Run Steam Vulkan Cube
    [Documentation]    Check that Vulkan Cube opens, reports a selected GPU, and exits successfully.
    Start Steam Tool In Terminal    vkcube    Cube    "$SNAP/bin/vkcube" --c 600 --suppress_popups
    ${shown}    Run Keyword And Return Status
    ...    Match Text    regex:(?im)^(?:Vkcube(?: X11| Xlib| Wayland)?|Vulkan Cube)$    25
    Verify Steam Tool Exit Status    Cube
    Should Be True    ${shown}    The Vulkan Cube window did not appear.
    Match Text    Selected GPU    10

Run Steam System Report CLI
    [Documentation]    Check that the CLI report includes the Steam revision without submitting the report.
    [Setup]    Connect Steam Report Interfaces
    Run Steam Tool In Terminal    report    Report CLI    "$SNAP/bin/steamreport" --cli --no-submit
    Match Text    regex:(?im)^steam[_ ]?revision:    10

Run Steam System Report GUI
    [Documentation]    Check that the report dialog shows hardware information and the Steam revision without submitting the report.
    [Setup]    Connect Steam Report Interfaces
    Start Steam Tool In Terminal    report    Report GUI    "$SNAP/bin/steamreport" --no-submit
    ${shown}    Run Keyword And Return Status    Match Text    Below is the hardware information    20
    TRY
        Should Be True    ${shown}    The Steam System Report dialog did not appear.
        Match Text    regex:(?im)^steam[_ ]?revision:    10
    FINALLY
        IF    ${shown}    Close Current Window
        Verify Steam Tool Exit Status    Report GUI
    END

Run Steam GLX Info
    [Documentation]    Check that the confined glxinfo tool reports an OpenGL renderer.
    Run Steam Tool In Terminal
    ...    glxinfo    OpenGL    set -o pipefail; "$SNAP/bin/glxinfo" -B | grep -F "OpenGL renderer string:"
    Match Text    OpenGL renderer string    10

Run Steam Vulkan Info
    [Documentation]    Check that the confined vulkaninfo tool reports a Vulkan device name.
    Run Steam Tool In Terminal    vulkaninfo    Vulkan    "$SNAP/bin/vulkaninfo" --summary
    Match Text    deviceName    10

Run Steam Built-In Graphics Tests
    [Documentation]    Check that the snap's bundled graphics test script reports passing GLX and Vulkan checks.
    Run Steam Tool In Terminal    test    Graphics    "$SNAP/tests/run.sh"
    Match Text    GLX passed    10
    Match Text    Vulkan passed    10


*** Keywords ***
Prepare Steam Tool Tests
    [Documentation]    Ensure a desktop session is active, then install Steam and leave the terminal open for the tests.
    Ensure Desktop Session
    Install Steam Snap

Connect Steam Report Interfaces
    [Documentation]    Grant the Steam snap access to system and hardware information for the report tests.
    Run Sudo Command In Terminal
    ...    sudo -k sh -ec 'snap connect steam:system-observe; snap connect steam:hardware-observe'

Run Steam Tool In Terminal
    [Documentation]    Run a confined Steam utility and require a successful exit before checking its output.
    [Arguments]    ${app}    ${label}    ${command}
    Start Steam Tool In Terminal    ${app}    ${label}    ${command}
    Verify Steam Tool Exit Status    ${label}

Start Steam Tool In Terminal
    [Documentation]    Start the confined utility and report its exit status or the outer timeout.
    [Arguments]    ${app}    ${label}    ${command}    ${timeout}=60
    Run Simple Command    clear
    Run Simple Command
    ...    LC_ALL=C timeout -k 5s ${timeout}s snap run --shell steam.${app} -c '${command}; echo ${label} exit status: $?'; watchdog=$?; test "$watchdog" != 124 || echo ${label} exit status: $watchdog

Verify Steam Tool Exit Status
    [Documentation]    Read the labeled exit status from the guest terminal and compare it with the expected status.
    [Arguments]    ${label}    ${expected_status}=0
    ${pattern}    Set Variable    (?im)^${label} exit status: +[0-9]{1,3}$
    ${_}    ${image}    Match Text    regex:${pattern}    75
    ${screen}    Read Text    ${image}
    ${status}    Evaluate    int(re.search($pattern, $screen).group().split(':')[1])    modules=re
    Should Be Equal As Integers    ${status}    ${expected_status}    msg=${label} exit status
