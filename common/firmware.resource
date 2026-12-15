*** Settings ***
Documentation       Shared keywords for the OVMF firmware menus. The menu keywords skip when the run has no VM.
...                 Confirm Firmware TPM Prompt also works on other firmware: set FW_TPM_PROMPT and FW_TPM_CONFIRM_KEY.

Resource            kvm.resource


*** Variables ***
${FW_SELECTED_COLOR}        152,152,152
${FW_TEXT_ROW_HEIGHT}       19
${FW_TPM_PROMPT}            Press F12
${FW_TPM_CONFIRM_KEY}       F12


*** Keywords ***
Require OVMF Firmware
    [Documentation]    Skip when the run has no VM, the only machines that boot OVMF.
    ...    The runners always pass the VM's vsock CID, so a run without CID has no VM.
    ${cid}=    Get Variable Value    $CID
    Skip If    not $cid    Requires a VM booting OVMF.

Press ${key} Until Match Text
    [Documentation]    Repeatedly press a key until the given text is matched.
    ...    Waits before each read, because a screenshot taken right after a key still shows the old screen.
    ...    The default retries allow two laps of the six-row front page menu.
    [Arguments]    ${text}    ${color}=None    ${timeout}=2    ${retries}=12
    FOR    ${_}    IN RANGE    ${retries}
        BuiltIn.Sleep    1
        ${match}=    Run Keyword And Return Status    Match Text    ${text}    color=${color}    timeout=${timeout}
        IF    ${match}    RETURN
        Keys Combo    ${key}
    END
    Fail    Did not match '${text}' after pressing ${key} ${retries} times

Enter Firmware Settings
    [Documentation]    Enter Firmware Settings from GRUB
    Require OVMF Firmware
    Match Text    GRUB
    Type String    cfwsetup
    Keys Combo    Return
    Match Text    Standard PC    60

Toggle Secure Boot
    [Documentation]    Toggle Secure Boot in Firmware Settings
    Require OVMF Firmware
    Press Down Until Match Text    Device Manager    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    Press Down Until Match Text    Secure Boot Configuration    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    Press Down Until Match Text    Toggle Checkbox    color=${FW_SELECTED_COLOR}
    Keys Combo    space
    Match Text    Configuration changed
    Keys Combo    space
    Save Firmware Changes And Select Continue
    Match Text    Configuration changed
    Keys Combo    Return

Wait For Firmware Front Page
    [Documentation]    Wait for the firmware front page after a reboot to firmware setup.
    ...    OVMF from edk2-stable202505 on opens its boot menu instead, where
    ...    EFI Firmware Setup leads to the front page.
    Require OVMF Firmware
    FOR    ${_}    IN RANGE    60
        Restart Video Input
        ${front_page}=    Run Keyword And Return Status    Match Text    Device Manager    5
        IF    ${front_page}    RETURN
        ${boot_menu}=    Run Keyword And Return Status    Match Text    Please select boot device    1
        IF    ${boot_menu}    Open Firmware Setup From Boot Menu
    END
    Fail    The firmware front page did not open

Open Firmware Setup From Boot Menu
    [Documentation]    Choose EFI Firmware Setup in OVMF's boot menu.
    ...    The menu opens on its first entry and draws every entry in the same
    ...    text color, so count the text rows from the title to EFI Firmware Setup.
    ...    A border row separates the title from the first entry.
    Require OVMF Firmware
    ${title}=    Get Text Position    Please select boot device
    ${entry}=    Get Text Position    EFI Firmware Setup
    ${downs}=    Evaluate    round(($entry[1] - $title[1]) / ${FW_TEXT_ROW_HEIGHT}) - 2
    FOR    ${_}    IN RANGE    ${downs}
        Keys Combo    Down
    END
    Keys Combo    Return

Confirm Firmware TPM Prompt
    [Documentation]    Approve the firmware's TPM physical presence prompt and wait for it to clear.
    ...    The defaults match OVMF; set FW_TPM_PROMPT and FW_TPM_CONFIRM_KEY for other firmware.
    FOR    ${_}    IN RANGE    24
        Restart Video Input
        ${prompt}=    Run Keyword And Return Status    Match Text    ${FW_TPM_PROMPT}    5
        IF    ${prompt}    BREAK
    END
    IF    not ${prompt}
        Fail    Firmware TPM confirmation prompt did not appear
    END
    FOR    ${_}    IN RANGE    10
        Keys Combo    ${FW_TPM_CONFIRM_KEY}
        BuiltIn.Sleep    1
        Restart Video Input
        ${still_shown}=    Run Keyword And Return Status    Match Text    ${FW_TPM_PROMPT}    2
        IF    not ${still_shown}    RETURN
    END
    Fail    Firmware TPM confirmation prompt did not clear after pressing ${FW_TPM_CONFIRM_KEY}

Enable SHA256 PCR Bank In Firmware
    [Documentation]    Enable the SHA256 PCR bank in OVMF TCG2 Configuration and approve the PPI prompt.
    Require OVMF Firmware
    Open Firmware TCG2 Configuration
    # PCR Bank: SHA1 is the first checkbox row below No Action, and PCR Bank: SHA256 is one row below it
    Press Down Until Match Text    Toggle Checkbox    color=${FW_SELECTED_COLOR}    retries=15
    Keys Combo    Down
    Keys Combo    space
    Save Firmware Changes And Select Continue
    ${cfg_changed}=    Run Keyword And Return Status    Match Text    Configuration changed    10
    IF    ${cfg_changed}
        Keys Combo    Return
    ELSE
        Reset System From Firmware Front Page
    END
    Confirm Firmware TPM Prompt

Exit Firmware Setup Via Continue
    [Documentation]    Leave the firmware setup front page via Continue without resetting the session.
    Require OVMF Firmware
    Wait For Firmware Front Page
    Press Down Until Match Text    Continue    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    ${boot_menu}=    Run Keyword And Return Status    Match Text    Please select boot device    10
    IF    ${boot_menu}    Keys Combo    Escape

Reset System From Firmware Front Page
    [Documentation]    Reset the machine from the firmware front page to start a clean boot session.
    Require OVMF Firmware
    Wait For Firmware Front Page
    Press Down Until Match Text    Cold reset    retries=10
    Keys Combo    Return

Open Firmware TCG2 Configuration
    [Documentation]    Navigate from the firmware front page to TCG2 Configuration's operation row.
    [Tags]    robot:private
    Press Down Until Match Text    Device Manager    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    # OCR scores "TCG2 Configuration" close to the other "... Configuration" entries
    Press Down Until Match Text    TCG2    color=${FW_SELECTED_COLOR}    retries=20
    Keys Combo    Return
    # A one-of row highlights its value, not its label
    Press Down Until Match Text    No Action    color=${FW_SELECTED_COLOR}    retries=25

Save Firmware Changes And Select Continue
    [Documentation]    Save changes with F10, return to the front page and choose Continue.
    [Tags]    robot:private
    Keys Combo    F10
    Match Text    Save configuration changes?
    Keys Combo    y
    Keys Combo    Esc
    Keys Combo    Esc
    Press Down Until Match Text    Continue    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
