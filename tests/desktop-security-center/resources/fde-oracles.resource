*** Settings ***
Documentation       Guest-side snapd, secboot and LUKS2 verification keywords for TPM-FDE repair suites.

Resource            ${CURDIR}/../common/guest-shell.resource


*** Variables ***
${DEFAULT_RECOVERY_KEY}     27923-40354-64135-46675-37087-49770-10618-41883
${RECOVERY_KEY}             ${DEFAULT_RECOVERY_KEY}
${FDE_CHECK_SCRIPT}
...                         import json, struct, subprocess, sys;
...                         mode, arg = sys.argv[1], sys.argv[2];
...                         key = open(arg, encoding="utf-8").read().strip() if mode.endswith("-file") else arg.strip();
...                         groups = key.split("-");
...                         assert len(groups) == 8, f"expected 8 recovery key groups, got {len(groups)}";
...                         raw = b"".join(struct.pack("<H", int(g, 10)) for g in groups);
...                         payload = json.dumps({"action": "check-recovery-key", "recovery-key": key}).encode();
...                         api_cmd = ["snap", "debug", "api", "-X", "POST", "-H", "Content-Type: application/json", "/v2/system-volumes"];
...                         resp = json.loads(subprocess.run(api_cmd, input=payload, capture_output=True, check=True).stdout.decode());
...                         disks = ["/dev/disk/by-label/ubuntu-data-enc", "/dev/disk/by-label/ubuntu-save-enc"];
...                         luks_cmd = ["cryptsetup", "open", "--test-passphrase", "--batch-mode", "--key-file", "-"];
...                         results = [subprocess.run([*luks_cmd, d], input=raw, capture_output=True).returncode == 0 for d in disks];
...                         expected_code = 200 if mode.startswith("accept") else 400;
...                         assert resp.get("status-code") == expected_code, f"unexpected check-recovery-key status: {resp.get('status-code')}";
...                         assert all(results) if mode.startswith("accept") else not any(results), f"unexpected cryptsetup results: {results}"


*** Keywords ***
Close Guest Shell
    [Documentation]    Close all active guest SSH connections so logind sees only the local desktop session.
    SSHLibrary.Close All Connections

Reboot Guest
    [Documentation]    Trigger a clean guest reboot and close SSH connections immediately.
    Wait For Guest Shell
    Run In Guest As Root    nohup systemctl reboot >/dev/null 2>&1 &
    SSHLibrary.Close All Connections

Reboot Guest To Firmware Setup
    [Documentation]    Reboot the guest directly into UEFI firmware setup and close SSH connections.
    Wait For Guest Shell
    Run In Guest As Root    nohup systemctl reboot --firmware-setup >/dev/null 2>&1 &
    SSHLibrary.Close All Connections

Get Guest Boot ID
    [Documentation]    Return the guest's current kernel boot ID.
    Wait For Guest Shell
    ${boot_id}=    Run In Guest    cat /proc/sys/kernel/random/boot_id
    RETURN    ${boot_id.strip()}
    [Teardown]    SSHLibrary.Close All Connections

Wait For New Guest Boot
    [Documentation]    Wait until the guest comes back on a different kernel boot ID.
    [Arguments]    ${previous_boot_id}
    Wait Until Keyword Succeeds    300s    5s    Guest Boot ID Should Differ    ${previous_boot_id}
    [Teardown]    SSHLibrary.Close All Connections

Enroll Guest Auth
    [Documentation]    Enroll a PIN or passphrase via snapd's system-volumes API and wait until Done.
    [Arguments]    ${mode}    ${secret}
    Wait For Guest Shell
    ${body}=    Evaluate
    ...    json.dumps({"action": "replace-platform-key", "auth-mode": $mode, $mode: $secret})
    ...    modules=json
    ${quoted_body}=    Evaluate    shlex.quote($body)    modules=shlex
    ${raw}=    Run In Guest As Root
    ...    printf '%s' ${quoted_body} | snap debug api -X POST -H 'Content-Type: application/json' /v2/system-volumes
    ${change_id}=    Evaluate    json.loads($raw)["change"]    modules=json
    Should Not Be Empty    ${change_id}
    Wait Until Keyword Succeeds    120s    1s    Snap Change Should Be Done    ${change_id}
    SSHLibrary.Close All Connections
    Assert Guest Auth Mode    ${mode}
    [Teardown]    SSHLibrary.Close All Connections

Assert Guest Auth Mode
    [Documentation]    Assert the active authentication mode on system-data's default platform keyslot.
    [Arguments]    ${expected_mode}
    Wait For Guest Shell
    ${raw}=    Run In Guest As Root    snap debug api /v2/system-volumes
    ${actual_mode}=    Evaluate
    ...    json.loads($raw)["result"]["by-container-role"]["system-data"]["keyslots"]["default"].get("auth-mode", "none")
    ...    modules=json
    Should Be Equal    ${actual_mode}    ${expected_mode}
    [Teardown]    SSHLibrary.Close All Connections

Get Storage Encrypted JSON
    [Documentation]    Wait until snapd's storage-encrypted endpoint finishes boot initialization and return its JSON.
    Wait For Guest Shell
    ${raw}=    Wait Until Keyword Succeeds    120s    1s    Fetch Initialized Storage Encrypted JSON
    RETURN    ${raw}
    [Teardown]    SSHLibrary.Close All Connections

Assert Storage Encrypted State
    [Documentation]    Assert status, auto-repair-result and exact recommendations from storage-encrypted.
    [Arguments]    ${expected_status}    ${expected_autorepair}    @{expected_recommendations}
    ${result}=    Get Storage Encrypted Result
    Should Be Equal    ${result}[status]    ${expected_status}
    Should Be Equal    ${result}[auto-repair-result]    ${expected_autorepair}
    ${actual_recs}=    Evaluate    sorted($result.get("recommendations") or [])
    ${expected_recs}=    Evaluate    sorted($expected_recommendations)
    Should Be Equal    ${actual_recs}    ${expected_recs}

Assert Storage Encrypted Has Recommendation
    [Documentation]    Assert status, auto-repair-result and presence of a recommendation in storage-encrypted.
    [Arguments]    ${expected_status}    ${expected_autorepair}    ${expected_recommendation}
    ${result}=    Get Storage Encrypted Result
    Should Be Equal    ${result}[status]    ${expected_status}
    Should Be Equal    ${result}[auto-repair-result]    ${expected_autorepair}
    ${actual_recs}=    Evaluate    list($result.get("recommendations") or [])
    Should Contain    ${actual_recs}    ${expected_recommendation}

Assert Running System Check Issue
    [Documentation]    Query /v2/systems?running=true before opening Repair and assert an issue kind and actions.
    [Arguments]    ${expected_kind}    @{expected_actions}
    Wait For Guest Shell
    ${raw}=    Run In Guest As Root    snap debug api '/v2/systems?running=true'
    Assert Check Response Contains Issue    ${raw}    ${expected_kind}    @{expected_actions}
    [Teardown]    SSHLibrary.Close All Connections

Assert Active Repair Check Issue
    [Documentation]    Inspect snapd's active repair check context via empty fix-action without resetting proceed state.
    [Arguments]    ${expected_kind}    @{expected_actions}
    Wait For Guest Shell
    ${raw}=    Run In Guest As Root
    ...    printf '%s' '{"action":"fix-encryption-support","fix-action":""}' | snap debug api -X POST -H 'Content-Type: application/json' /v2/systems
    Assert Check Response Contains Issue    ${raw}    ${expected_kind}    @{expected_actions}
    [Teardown]    SSHLibrary.Close All Connections

Record Snap Changes Baseline
    [Documentation]    Return the highest numeric snapd change ID currently recorded.
    Wait For Guest Shell
    ${raw}=    Run In Guest As Root    snap debug api '/v2/changes?select=all'
    ${max_id}=    Evaluate
    ...    max([int(c["id"]) for c in (json.loads($raw).get("result") or [])], default=0)
    ...    modules=json
    RETURN    ${max_id}
    [Teardown]    SSHLibrary.Close All Connections

Wait For Snapd FDE Changes Ready
    [Documentation]    Wait until all snapd FDE changes in flight have reached a terminal status.
    Wait For Guest Shell
    Wait Until Keyword Succeeds    120s    1s    No Snapd FDE Changes Should Be In Flight
    [Teardown]    SSHLibrary.Close All Connections

Assert No Reprovision Change Since
    [Documentation]    Assert no fde-reprovision change was created after baseline_id.
    [Arguments]    ${baseline_id}=0
    Wait For Guest Shell
    ${changes}=    Get Reprovision Changes Since    ${baseline_id}
    Should Be Empty    ${changes}    msg=Unexpected fde-reprovision changes: ${changes}
    [Teardown]    SSHLibrary.Close All Connections

Assert Reprovision Failed Since
    [Documentation]    Assert an fde-reprovision change after baseline_id failed with expected_error_substring; return its ID.
    [Arguments]    ${baseline_id}    ${expected_error_substring}
    Wait For Guest Shell
    ${chg_id}=    Wait Until Keyword Succeeds
    ...    120s    1s    Latest Reprovision Since Should Have Failed    ${baseline_id}    ${expected_error_substring}
    RETURN    ${chg_id}
    [Teardown]    SSHLibrary.Close All Connections

Assert Reprovision Change Done
    [Documentation]    Assert the latest fde-reprovision change succeeded and temporary LUKS2 tokens were cleaned up.
    [Arguments]    ${baseline_id}=0
    Wait For Guest Shell
    Wait Until Keyword Succeeds    120s    1s    Latest Reprovision Since Should Be Done    ${baseline_id}
    FOR    ${disk}    IN    /dev/disk/by-label/ubuntu-data-enc    /dev/disk/by-label/ubuntu-save-enc
        ${luks_raw}=    Run In Guest As Root    cryptsetup luksDump --dump-json-metadata ${disk}
        ${leftovers}=    Evaluate
        ...    [t.get("ubuntu_fde_name", "") for t in (json.loads($luks_raw).get("tokens") or {}).values() if t.get("ubuntu_fde_name", "") == "snapd-active-key-backup" or t.get("ubuntu_fde_name", "").startswith("snapd-reprovision-")]
        ...    modules=json
        Should Be Empty    ${leftovers}    msg=Leftover reprovision tokens on ${disk}: ${leftovers}
    END
    ${vols_raw}=    Run In Guest As Root    snap debug api /v2/system-volumes
    ${roles}=    Evaluate    json.loads($vols_raw)["result"]["by-container-role"]    modules=json
    FOR    ${role}    IN    system-data    system-save
        ${slots}=    Evaluate    list($roles[$role]["keyslots"].keys())
        Should Contain    ${slots}    default
        Should Contain    ${slots}    default-recovery
    END
    [Teardown]    SSHLibrary.Close All Connections

Assert Recovery Key Valid
    [Documentation]    Verify snapd and cryptsetup accept recovery_key on ubuntu-data-enc and ubuntu-save-enc.
    [Arguments]    ${recovery_key}=${RECOVERY_KEY}
    Wait For Guest Shell
    Run Recovery Key Check    accept-value    ${recovery_key}
    [Teardown]    SSHLibrary.Close All Connections

Assert Recovery Key Rejected
    [Documentation]    Verify snapd and cryptsetup reject recovery_key on ubuntu-data-enc and ubuntu-save-enc.
    [Arguments]    ${recovery_key}
    Wait For Guest Shell
    Run Recovery Key Check    reject-value    ${recovery_key}
    [Teardown]    SSHLibrary.Close All Connections

Assert Recovery Key File Rejected
    [Documentation]    Verify snapd and cryptsetup reject the recovery key stored at key_path in the guest.
    [Arguments]    ${key_path}
    Wait For Guest Shell
    Run Recovery Key Check    reject-file    ${key_path}
    [Teardown]    SSHLibrary.Close All Connections

Assert Recovery Keys Rotated
    [Documentation]    Verify the saved recovery key unlocks both encrypted containers and old_key is rejected.
    [Arguments]    ${old_key}=${RECOVERY_KEY}    ${new_key_path}=/home/ubuntu/recovery-key.txt
    Wait For Guest Shell
    Run Recovery Key Check    accept-file    ${new_key_path}
    Run Recovery Key Check    reject-value    ${old_key}
    [Teardown]    SSHLibrary.Close All Connections

Run Recovery Key Check
    [Documentation]    Execute FDE_CHECK_SCRIPT in the guest with mode and target argument.
    [Tags]    robot:private
    [Arguments]    ${mode}    ${target}
    ${quoted_py}=    Evaluate    shlex.quote($FDE_CHECK_SCRIPT)    modules=shlex
    ${quoted_target}=    Evaluate    shlex.quote($target)    modules=shlex
    Run In Guest As Root    python3 -c ${quoted_py} ${mode} ${quoted_target}

Get Storage Encrypted Result
    [Documentation]    Return the parsed result object from snapd's initialized storage-encrypted endpoint.
    [Tags]    robot:private
    ${raw}=    Get Storage Encrypted JSON
    ${result}=    Evaluate    json.loads($raw)["result"]    modules=json
    RETURN    ${result}

Get Reprovision Changes Since
    [Documentation]    Return all fde-reprovision changes created after baseline_id.
    [Tags]    robot:private
    [Arguments]    ${baseline_id}
    ${raw}=    Run In Guest As Root    snap debug api '/v2/changes?select=all'
    ${changes}=    Evaluate
    ...    [c for c in (json.loads($raw).get("result") or []) if c.get("kind") == "fde-reprovision" and int(c["id"]) > int($baseline_id)]
    ...    modules=json
    RETURN    ${changes}

Get Latest Ready Reprovision Change Since
    [Documentation]    Return the latest fde-reprovision change after baseline_id once all are ready.
    [Tags]    robot:private
    [Arguments]    ${baseline_id}
    ${changes}=    Get Reprovision Changes Since    ${baseline_id}
    Should Not Be Empty    ${changes}
    ${all_ready}=    Evaluate    all(c.get("ready") for c in $changes)
    Should Be True    ${all_ready}
    ${latest}=    Evaluate    max($changes, key=lambda c: int(c["id"]))
    RETURN    ${latest}

Snap Change Should Be Done
    [Documentation]    Fail unless snapd change_id is ready with status Done.
    [Tags]    robot:private
    [Arguments]    ${change_id}
    ${raw}=    Run In Guest As Root    snap debug api /v2/changes/${change_id}
    ${chg}=    Evaluate    json.loads($raw)["result"]    modules=json
    Should Be True    ${chg}[ready]
    Should Be Equal    ${chg}[status]    Done    msg=Change ${change_id} failed: ${chg.get('err')}

Fetch Initialized Storage Encrypted JSON
    [Documentation]    Fail while storage-encrypted reports indeterminate or not-initialized.
    [Tags]    robot:private
    ${raw}=    Run In Guest As Root    snap debug api /v2/system-info/storage-encrypted
    ${res}=    Evaluate    json.loads($raw)["result"]    modules=json
    Should Not Be Equal    ${res}[status]    indeterminate
    Should Not Be Equal    ${res}[auto-repair-result]    not-initialized
    RETURN    ${raw.strip()}

No Snapd FDE Changes Should Be In Flight
    [Documentation]    Fail while any fde-* snapd change is still running.
    [Tags]    robot:private
    ${raw}=    Run In Guest As Root    snap debug api '/v2/changes?select=all'
    ${in_flight}=    Evaluate
    ...    [c["id"] for c in (json.loads($raw).get("result") or []) if str(c.get("kind", "")).startswith("fde-") and not c.get("ready")]
    ...    modules=json
    Should Be Empty    ${in_flight}

Latest Reprovision Since Should Have Failed
    [Documentation]    Fail unless an fde-reprovision change after baseline_id finished with expected_error_substring.
    [Tags]    robot:private
    [Arguments]    ${baseline_id}    ${expected_error_substring}
    ${latest}=    Get Latest Ready Reprovision Change Since    ${baseline_id}
    Should Contain    ${{("Error", "Undone")}}    ${latest}[status]
    ${err_text}=    Evaluate    $latest.get("err") or ""
    Should Contain    ${err_text}    ${expected_error_substring}
    RETURN    ${latest}[id]

Latest Reprovision Since Should Be Done
    [Documentation]    Fail unless an fde-reprovision change after baseline_id finished with status Done.
    [Tags]    robot:private
    [Arguments]    ${baseline_id}
    ${latest}=    Get Latest Ready Reprovision Change Since    ${baseline_id}
    Should Be Equal    ${latest}[status]    Done    msg=fde-reprovision failed: ${latest.get('err')}

Assert Check Response Contains Issue
    [Documentation]    Parse a /v2/systems JSON payload and verify expected_kind and actions.
    [Tags]    robot:private
    [Arguments]    ${raw_json}    ${expected_kind}    @{expected_actions}
    ${errors}=    Evaluate
    ...    json.loads($raw_json)["result"]["storage-encryption"].get("availability-check-errors") or []
    ...    modules=json
    ${matching}=    Evaluate    [e for e in $errors if e.get("kind") == $expected_kind]
    Should Not Be Empty
    ...    ${matching}
    ...    msg=Expected issue '${expected_kind}' in {[e.get('kind') for e in $errors]}
    ${actual_actions}=    Evaluate    list($matching[0].get("actions") or [])
    ${expected_list}=    Evaluate    list($expected_actions)
    Should Be Equal    ${actual_actions}    ${expected_list}

Guest Boot ID Should Differ
    [Documentation]    Fail unless the guest shell is reachable and reports a new boot ID.
    [Tags]    robot:private
    [Arguments]    ${previous_boot_id}
    Open Guest Shell
    ${current}=    Run In Guest    cat /proc/sys/kernel/random/boot_id
    Should Not Be Equal    ${current.strip()}    ${previous_boot_id}
