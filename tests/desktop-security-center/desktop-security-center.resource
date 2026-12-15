*** Settings ***
Documentation       Shared resources for Security Center application and TPM-FDE repair testing

Resource            kvm.resource
Resource            ${Y}/common/common.resource
Resource            ${Y}/common/libvirt.resource
Resource            ${Y}/resources/fde-oracles.resource
Library             OperatingSystem
Library             String


*** Variables ***
${Y}    ${CURDIR}


*** Keywords ***
Open Security Center
    [Documentation]    Opens the Security Center
    Open Terminal
    Type String    desktop-security-center
    Keys Combo    Return

Click Security Center Icon
    [Documentation]    Opens the Security Center via clicking its icon
    Move Pointer To ${Y}/generic/security-center-icon.png
    EzClick

Open Disk Encryption Tab
    [Documentation]    Opens the Disk Encryption Tab in the Security Center
    Move Pointer To Disk encryption
    EzClick
    Match Text    Hardware-backed encryption is enabled

Open Disk Encryption Page
    [Documentation]    Launch Security Center via the user systemd manager and open Disk encryption.
    ...    The sidebar can ignore a click made while the new window is still settling, so click again
    ...    until the page shows.
    Wait For Guest Shell
    Run In Guest
    ...    export XDG_RUNTIME_DIR="/run/user/$(id -u)"; for _ in $(seq 1 30); do systemctl --user show-environment 2>/dev/null | grep -q '^WAYLAND_DISPLAY=' && break; sleep 1; done; systemctl --user show-environment | grep -q '^WAYLAND_DISPLAY=' && systemd-run --user --collect /snap/bin/desktop-security-center
    SSHLibrary.Close All Connections
    Match Text    Disk encryption    60
    Wait Until Keyword Succeeds    3x    1s    Click Disk Encryption Sidebar Entry

Click Disk Encryption Sidebar Entry
    [Documentation]    Click Disk encryption in the sidebar and wait for the page to show.
    [Tags]    robot:private
    Move To Matched Text    Disk encryption    30
    EzClick
    Match Text    Hardware-backed encryption    20

Close Security Center
    [Documentation]    Close Security Center and any open terminal so session inhibitors do not block reboot.
    Wait For Guest Shell
    Run In Guest    pkill -f '[s]ecurity_center' || true
    Run In Guest    pkill -f '[d]esktop-security-center' || true
    Run In Guest    pkill -f '[p]tyxis' || true
    SSHLibrary.Close All Connections
    BuiltIn.Sleep    1

Log In To Desktop
    [Documentation]    Enable GDM automatic login over SSH on first boot and wait for the desktop.
    ${on_desktop}=    Run Keyword And Return Status    Match    ${X}/circle-of-friends.png    2
    IF    ${on_desktop}    RETURN
    Wait For Guest Shell
    Run In Guest As Root
    ...    if ! grep -q '^AutomaticLoginEnable=true' /etc/gdm3/custom.conf 2>/dev/null; then rm -f /home/ubuntu/.local/share/keyrings/*.keyring; printf '%s\n' '[daemon]' 'AutomaticLoginEnable=true' 'AutomaticLogin=ubuntu' >/etc/gdm3/custom.conf; sync /etc/gdm3/custom.conf; systemctl restart display-manager; fi
    SSHLibrary.Close All Connections
    FOR    ${_}    IN RANGE    24
        Restart Video Input
        ${ready}=    Run Keyword And Return Status    Match    ${X}/circle-of-friends.png    5
        IF    ${ready}    RETURN
    END
    Fail    Desktop session did not appear within 120 seconds

Open Camera Snaps Page
    [Documentation]    Opens the camera interface snaps page on the App Permissions page
    Move Pointer To ${Y}/generic/camera-icon.png
    EzClick
    Match Text    "Allow apps to access your cameras."

Check Recovery Key Success
    [Documentation]    Check a valid recovery key in the Security Center
    Move Pointer To Check
    ${RECOVERY_KEY}=    Get Variable Value    ${recovery_key}    ${DEFAULT_RECOVERY_KEY}
    EzClick
    Move Pointer To XXXX
    EzClick
    Type String    ${RECOVERY_KEY}
    Move Pointer To ${Y}/generic/check-recovery-key-button.png
    EzClick
    Authenticate With Polkit
    Match Text    Recovery key works

Check Recovery Key Failure
    [Documentation]    Check an invalid recovery key in the Security Center
    Move Pointer To Check
    EzClick
    Move Pointer To XXXX
    EzClick
    Type String    00000-00000-00000-00000-00000-00000-00000-00000
    Move Pointer To ${Y}/generic/check-recovery-key-button.png
    EzClick
    Authenticate With Polkit
    Match    ${Y}/generic/check-recovery-key-failure.png

Change Passphrase
    [Documentation]    Changes the systems passphrase from the Security Centers Disk Encryption Page
    [Arguments]    ${old}    ${new}
    Move Pointer To Change passphrase...
    EzClick
    Move Pointer To Current Passphrase
    EzClick
    Type String    ${old}
    Move Pointer To New Passphrase
    EzClick
    Type String    ${new}
    Move Pointer To Confirm Passphrase
    EzClick
    Type String    ${new}
    Move Pointer To ${Y}/generic/change-button.png
    EzClick
    Match    ${Y}/generic/change-passphrase-success.png

Boot With Passphrase
    [Documentation]    Boot the system using a passphrase
    [Arguments]    ${passphrase}
    Unlock Boot Prompt    passphrase for    ${passphrase}    passphrase

Boot With PIN
    [Documentation]    Unlock encrypted boot when prompted for a PIN.
    [Arguments]    ${pin}
    Unlock Boot Prompt    Enter PIN    ${pin}    PIN

Boot With Recovery Key
    [Documentation]    Unlock encrypted boot using the recovery key.
    [Arguments]    ${recovery_key}=${RECOVERY_KEY}
    Unlock Boot Prompt    recovery key for    ${recovery_key}    recovery key

Boot With Wrong PIN Then Recovery Key
    [Documentation]    Enter a wrong PIN at the boot prompt, then unlock with the recovery key.
    [Arguments]    ${wrong_pin}    ${recovery_key}=${RECOVERY_KEY}
    Boot With PIN    ${wrong_pin}
    BuiltIn.Sleep    3
    Boot With Recovery Key    ${recovery_key}

Start VM And Unlock With Recovery Key
    [Documentation]    Start a shut-off clone, unlock boot with the recovery key and log in to the desktop.
    [Arguments]    ${recovery_key}=${RECOVERY_KEY}
    Start VM And Reconnect Display
    Boot With Recovery Key    ${recovery_key}
    Log In To Desktop

Replace Host TPM And Unlock With Recovery Key
    [Documentation]    Force off the clone, wipe its swtpm state, unlock with the recovery key and log in.
    [Arguments]    ${recovery_key}=${RECOVERY_KEY}
    Force Off VM
    Replace VM TPM
    Start VM And Unlock With Recovery Key    ${recovery_key}

Replace Recovery Key
    [Documentation]    Replace the systems recovery key, validating it is saved to a file
    Move Pointer to Replace
    EzClick
    Authenticate With Polkit
    ${text}=    Read Text
    # Catch the recovery key line
    ${recovery_key_text}=    String.Get Line    ${text}    -11
    # String whitespace
    ${recovery_key}=    Replace String    ${recovery_key_text}    ${SPACE}    ${EMPTY}
    # QR code generates and shows recovery key
    Move Pointer to "Show QR code"
    EzClick
    Match Text    ${recovery_key}
    Move Pointer To ${Y}/generic/cross-button.png
    EzClick
    # We can save to a file
    Move Pointer to "Save to file"
    EzClick
    Move Pointer To ${Y}/generic/save-orange.png
    EzClick
    Move Pointer to "I saved"
    EzClick
    Move Pointer To ${Y}/generic/replace-recovery-key-button.png
    EzClick
    Match    ${Y}/generic/replace-recovery-key-success.png
    Move Pointer To ${Y}/generic/cross-button.png
    EzClick
    Move Pointer To ${Y}/generic/cross-button.png
    EzClick
    # cat recovery-key.txt to validate we saved the key
    Type String    cat /home/ubuntu/recovery-key.txt
    Keys Combo    Return
    Match Text    ${recovery_key}
    RETURN    ${recovery_key}

Test Unlock With Recovery Key
    [Documentation]    Reboot the system and boot using the recovery key
    [Arguments]    ${recovery_key}
    Start Application    reboot
    Wait Until Keyword Succeeds    25 seconds    3 seconds    Match Text    "Please enter the passphrase"
    Keys Combo    Return
    Match Text    "Please enter the recovery"
    Type String    ${recovery_key}
    Keys Combo    Return
    Log In

Authenticate With Polkit
    [Documentation]    Authenticate using a polkit prompt
    Match Text    Authentication Required    60
    Move To Matched Text    Password    15
    EzClick
    Type String    ubuntu
    Move To Matched Text    Authenticate    15
    EzClick

Move To Matched Text
    [Documentation]    Move the pointer to the center of the best OCR match for text.
    [Arguments]    ${text}    ${timeout}=15
    ${matches}    ${_}=    Match Text    ${text}    ${timeout}
    ${region}=    Set Variable    ${matches}[0][region]
    Hid.Move Pointer To Absolute    ${region.center.x}    ${region.center.y}

Click Image
    [Documentation]    Click an image template with retries for slow video frames.
    [Arguments]    ${path}
    ${matches}=    Wait Until Keyword Succeeds    3x    2s    Match    ${path}    60
    ${center}=    Get Center Of ${matches}[0]
    Hid.Move Pointer To Absolute    ${center}[0]    ${center}[1]
    EzClick

Wait For Repair Text
    [Documentation]    Wait for text in the Repair flow, answering polkit prompts whenever requested.
    [Arguments]    ${text}    ${cycles}=90
    FOR    ${_}    IN RANGE    ${cycles}
        ${polkit}=    Dismiss Polkit Prompt If Present
        IF    ${polkit}    CONTINUE
        ${seen}=    Run Keyword And Return Status    Match Text    ${text}    1
        IF    ${seen}    RETURN
    END
    Fail    Timed out waiting for Repair text: ${text}

Polkit Prompt Should Not Be Visible
    [Documentation]    Fail while the polkit Authentication Required prompt remains visible.
    ${shown}=    Run Keyword And Return Status    Match Text    Authentication Required    1
    Should Not Be True    ${shown}

Start Repair
    [Documentation]    Open the Repair dialog from the Disk encryption page banner.
    Match Text    Disk encryption needs repair    60
    Move To Matched Text    Start repair...    30
    EzClick
    Wait For Repair Text    Repair encryption

Ignore Virtual Machine Warning
    [Documentation]    Accept the running-in-vm warning in the Repair dialog and wait for it to advance.
    Proceed Past Repair Issue    The current environment is a virtual machine.

Proceed Past Repair Issue
    [Documentation]    Accept a proceed-only issue in the Repair dialog and wait for it to advance.
    [Arguments]    ${issue_text}    ${next_text}=${EMPTY}
    Wait For Repair Text    ${issue_text}
    FOR    ${_}    IN RANGE    20
        ${polkit}=    Dismiss Polkit Prompt If Present
        IF    ${polkit}    CONTINUE
        IF    $next_text
            ${advanced}=    Run Keyword And Return Status    Match Text    ${next_text}    1
            IF    ${advanced}    RETURN
        END
        ${current}=    Run Keyword And Return Status    Match Text    ${issue_text}    1
        IF    not ${current} and not $next_text    RETURN
        IF    ${current}
            ${proceed}=    Run Keyword And Return Status    Match Text    Ignore and continue    2
            IF    ${proceed}
                Move To Matched Text    Ignore and continue    10
                EzClick
                BuiltIn.Sleep    2
            END
        END
    END
    Fail    Repair dialog did not advance past '${issue_text}'

Acknowledge Pin Or Passphrase Removal
    [Documentation]    Confirm that existing PIN or passphrase authentication will be removed during repair.
    Wait For Repair Text    Any PIN and passphrase will be removed
    Click Repair Button

Save New Recovery Key
    [Documentation]    Save the newly generated recovery key via the desktop file chooser and tick acknowledgement.
    ...    A chooser whose last folder no longer exists opens with an "Unable to find" error, so close it first.
    [Arguments]    ${dest_path}=/home/ubuntu/recovery-key.txt
    Wait For Repair Text    New recovery key
    Match Text    Old recovery keys will stop working    30
    ${directory}    ${_}=    OperatingSystem.Split Path    ${dest_path}
    Should Be Equal    ${directory}    /home/ubuntu
    Remove Stale Guest Recovery Key File    ${dest_path}
    Move To Matched Text    Save to file    15
    EzClick
    Match Text    recovery-key.txt    60
    ${missing}=    Run Keyword And Return Status    Match Text    Unable to find    5
    IF    ${missing}    Keys Combo    Return
    Click Image    ${Y}/generic/save-orange.png
    Wait For Saved Guest Recovery Key File    ${dest_path}
    Wait Until Keyword Succeeds    15s    1s    Save File Dialog Should Not Be Visible
    BuiltIn.Sleep    1
    Wait For Repair Text    I saved
    Move To Matched Text    I saved    15
    EzClick
    BuiltIn.Sleep    1

Save File Dialog Should Not Be Visible
    [Documentation]    Fail while the GTK file chooser Save button remains on screen.
    ${shown}=    Run Keyword And Return Status    Match    ${Y}/generic/save-orange.png    1
    Should Not Be True    ${shown}

Confirm Repair
    [Documentation]    Click the Repair button on the recovery-key step and wait for the dialog to close.
    Click Repair Button
    Wait For Recovery Key Dialog To Close

Wait For Recovery Key Dialog To Close
    [Documentation]    Wait until the New recovery key dialog closes, answering polkit and retrying missed clicks.
    FOR    ${attempt}    IN RANGE    30
        ${polkit}=    Dismiss Polkit Prompt If Present
        IF    ${polkit}    CONTINUE
        ${shown}=    Run Keyword And Return Status    Match Text    Old recovery keys will stop working    1
        IF    not ${shown}    RETURN
        IF    ${attempt} == 4
            Run Keyword And Ignore Error    Click Repair Button
        ELSE IF    ${attempt} == 8
            Move To Matched Text    I saved    10
            EzClick
            BuiltIn.Sleep    1
            Run Keyword And Ignore Error    Click Repair Button
        END
        BuiltIn.Sleep    1
    END
    Fail    The recovery key dialog remained open after Confirm Repair

Click Repair Button
    [Documentation]    Click the standalone Repair button inside the Repair dialog.
    ${region}=    Wait Until Keyword Succeeds    30 seconds    1 second    Find Repair Button
    Hid.Move Pointer To Absolute    ${region.center.x}    ${region.center.y}
    EzClick

Find Repair Button
    [Documentation]    Return the region of the only text match that reads just "Repair".
    ${matches}    ${_}=    Match Text    Repair    1
    ${buttons}=    Evaluate    [m for m in $matches if m['text'].strip() == 'Repair']
    Length Should Be    ${buttons}    1
    RETURN    ${buttons}[0][region]

Wait For Repair Completed
    [Documentation]    Wait for the Disk encryption page to report healthy hardware-backed encryption, failing fast on error.
    FOR    ${_}    IN RANGE    60
        ${polkit}=    Dismiss Polkit Prompt If Present
        IF    ${polkit}    CONTINUE
        ${failed}=    Run Keyword And Return Status    Match Text    Something went wrong    1
        IF    ${failed}
            Fail    Security Center reported 'Something went wrong' instead of completing repair
        END
        ${enabled}=    Run Keyword And Return Status
        ...    Match Text    regex:(?m)^Hardware-backed encryption is enabled$    1
        IF    ${enabled}    BREAK
    END
    IF    not ${enabled}
        Fail    Timed out waiting for 'Hardware-backed encryption is enabled'
    END
    Wait Until Keyword Succeeds    60 seconds    2 seconds    Repair Banner Should Not Be Visible

Finish Repair And Verify Key Rotation
    [Documentation]    Save the new recovery key, confirm Repair and verify snapd completion and key rotation.
    [Arguments]    ${baseline}    ${old_key}=${RECOVERY_KEY}
    Save New Recovery Key
    Confirm Repair
    Wait For Repair Completed
    Assert Reprovision Change Done    ${baseline}
    Assert Recovery Keys Rotated    ${old_key}

Complete Standard Repair
    [Documentation]    Run the standard VM Repair dialog flow and verify snapd completion and key rotation.
    [Arguments]    ${open_page}=${True}    ${old_key}=${RECOVERY_KEY}
    ${baseline}=    Record Snap Changes Baseline
    IF    ${open_page}    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Finish Repair And Verify Key Rotation    ${baseline}    ${old_key}

Confirm Repair Rollback Preserves Original Key
    [Documentation]    Verify a failed Repair attempt rolled back its keyfile and preserved the original key.
    [Arguments]    ${baseline}    ${expected_error}    ${rejected_key_path}    ${original_key}=${RECOVERY_KEY}
    Assert Reprovision Failed Since    ${baseline}    ${expected_error}
    Assert Recovery Key File Rejected    ${rejected_key_path}
    Assert Recovery Key Valid    ${original_key}

Verify Unrepairable Issue Preserves State
    [Documentation]    Confirm Repair shows an unrepairable error, Escape closes it and snapd state is untouched.
    [Arguments]    ${issue_kind}    ${detail_text}
    ${baseline}=    Record Snap Changes Baseline
    Assert Storage Encrypted State    recovery    not-attempted    require-reprovision
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    ${issue_kind}
    Wait For Repair Text    Hardware-backed encryption could not be repaired
    Match Text    ${detail_text}    15
    Close Repair Dialog With Escape
    Match Text    Disk encryption needs repair    30
    Assert No Reprovision Change Since    ${baseline}
    Assert Recovery Key Valid

Repair Banner Should Not Be Visible
    [Documentation]    Fail if the Disk encryption needs repair banner is still visible on screen.
    ${banner}=    Run Keyword And Return Status    Match Text    Disk encryption needs repair    1
    Should Not Be True    ${banner}

Recovery Key Dialog Should Not Be Visible
    [Documentation]    Fail while the New recovery key warning remains visible.
    ${shown}=    Run Keyword And Return Status    Match Text    Old recovery keys will stop working    1
    Should Not Be True    ${shown}

Open Solution
    [Documentation]    Expand a collapsed solution entry in the Repair dialog's YaruExpansionPanel.
    [Arguments]    ${title}
    Wait For Repair Text    Solution
    Move To Matched Text    ${title}    15
    EzClick

Apply Solution
    [Documentation]    Click the action button inside an expanded Repair solution panel.
    [Arguments]    ${label}
    ${matches}    ${_}=    Match Text    ${label}    15
    ${only_label}=    Evaluate    [m for m in $matches if m['text'].strip().lower() == $label.strip().lower()]
    ${button}=    Evaluate    max($only_label or $matches, key=lambda m: m['region'].center.y)
    ${region}=    Set Variable    ${button}[region]
    Hid.Move Pointer To Absolute    ${region.center.x}    ${region.center.y}
    EzClick

Accept Clear TPM Risk And Apply Solution
    [Documentation]    Tick I understand the risk, click the TPM-clearing action and satisfy Check recovery key if shown.
    [Arguments]    ${button_label}    ${recovery_key}=${RECOVERY_KEY}
    Wait For Repair Text    I understand the risk
    Move To Matched Text    I understand the risk    15
    EzClick
    Apply Solution    ${button_label}
    ${needs_key_check}=    Run Keyword And Return Status
    ...    Match Text    Check that your recovery key works    5
    IF    ${needs_key_check}
        Move To Matched Text    XXXX    15
        EzClick
        Type String    ${recovery_key}
        Click Image    ${Y}/generic/check-recovery-key-button.png
        Wait For Repair Text    Recovery key works
        Apply Solution    ${button_label}
    END

Take Restart Solution
    [Documentation]    Follow snapd's reboot-required step to the Restart now confirmation screen.
    Wait For Repair Text    Restart is required.
    Open Solution    Solution 1: Restart
    Apply Solution    Continue
    Wait For Repair Text    Restart now

Confirm Repair Power Action
    [Documentation]    Click Restart now in the Repair dialog after closing any guest SSH sessions.
    SSHLibrary.Close All Connections
    Wait For Repair Text    Restart now
    Move To Matched Text    Restart now    15
    EzClick
    Dismiss Polkit Prompt If Present    timeout=5

Cancel Repair Dialog
    [Documentation]    Cancel out of the Repair dialog and confirm it closes.
    Wait For Repair Text    Cancel
    Move To Matched Text    Cancel    15
    EzClick
    Wait Until Keyword Succeeds    30s    1s    Recovery Key Dialog Should Not Be Visible

Close Repair Dialog With Escape
    [Documentation]    Dismiss an unactionable Repair dialog with Escape.
    Keys Combo    Escape
    BuiltIn.Sleep    1

Add PIN In Security Center
    [Documentation]    Enroll a new PIN through the Disk encryption page UI.
    [Arguments]    ${pin}
    Move To Matched Text    Add PIN...    30
    EzClick
    Wait For Repair Text    New PIN
    Move To Matched Text    New PIN    15
    EzClick
    Type String    ${pin}
    Move To Matched Text    Confirm PIN    15
    EzClick
    Type String    ${pin}
    Click Image    ${Y}/generic/add-button.png
    Wait For Repair Text    regex:Encryption PIN is enabled    120

Cold Reboot Repaired VM
    [Documentation]    Shut down the repaired clone cleanly, cold-boot it and verify active encryption.
    Close Security Center
    Shut Down VM Cleanly
    Start VM And Reconnect Display
    Log In To Desktop
    Assert Storage Encrypted State    active    not-attempted

Unlock Boot Prompt
    [Documentation]    Wait for a Plymouth disk unlock prompt matching prompt_text and submit secret.
    [Tags]    robot:private
    [Arguments]    ${prompt_text}    ${secret}    ${label}
    FOR    ${_}    IN RANGE    90
        Restart Video Input
        ${prompt}=    Run Keyword And Return Status    Match Text    ${prompt_text}    2
        IF    ${prompt}    BREAK
        BuiltIn.Sleep    2
    END
    IF    not ${prompt}    Fail    Boot ${label} prompt did not appear
    Type String    ${secret}
    Keys Combo    Return
    BuiltIn.Sleep    3

Dismiss Polkit Prompt If Present
    [Documentation]    Answer an active polkit prompt if visible and return whether one was handled.
    ...    A prompt that is still open after an attempt is answered again, up to 3 attempts in total.
    [Tags]    robot:private
    [Arguments]    ${timeout}=1
    ${auth}=    Run Keyword And Return Status    Match Text    Authentication Required    ${timeout}
    IF    ${auth}
        FOR    ${attempt}    IN RANGE    1    4
            Authenticate With Polkit
            ${closed}=    Run Keyword And Return Status
            ...    Wait Until Keyword Succeeds    15s    1s    Polkit Prompt Should Not Be Visible
            IF    ${closed}    RETURN    ${auth}
            Log Screenshot    Polkit prompt still visible after attempt ${attempt}
        END
        Fail    The polkit prompt stayed open after 3 authentication attempts
    END
    RETURN    ${auth}

Remove Stale Guest Recovery Key File
    [Documentation]    Delete any existing recovery key file at path before opening the save chooser.
    [Tags]    robot:private
    [Arguments]    ${path}
    Wait For Guest Shell
    ${quoted}=    Evaluate    shlex.quote($path)    modules=shlex
    Run In Guest    rm -f /home/ubuntu/recovery-key.txt ${quoted}
    [Teardown]    SSHLibrary.Close All Connections

Wait For Saved Guest Recovery Key File
    [Documentation]    Wait until the saved recovery key file is non-empty and synced to disk.
    [Tags]    robot:private
    [Arguments]    ${path}
    Wait For Guest Shell
    ${quoted}=    Evaluate    shlex.quote($path)    modules=shlex
    Wait Until Keyword Succeeds    30s    1s    Run In Guest    test -s /home/ubuntu/recovery-key.txt
    IF    $path != '/home/ubuntu/recovery-key.txt'
        Run In Guest    mv -f /home/ubuntu/recovery-key.txt ${quoted}
    END
    Run In Guest    sync ${quoted} /home/ubuntu
    [Teardown]    SSHLibrary.Close All Connections
