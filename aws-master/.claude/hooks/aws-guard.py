#!/usr/bin/env python3
"""PreToolUse guard for the aws-master agent (Zapp AWS accounts & security).

Policy (see CLAUDE.md "Reglas de seguridad"):
  - Read-only AWS calls run freely.
  - Reading secrets, keys, credential files/caches or data-plane content is DENIED.
  - Any AWS call that is not a known read-only call returns "ask" (user must confirm).
  - Edits outside this workspace and the Zapp brain return "ask".
  - Edits to this workspace's .claude/ and scripts/ also return "ask": scripts run
    without inspection by this hook, so changing them must be approved.
"""
import json
import os
import re
import shlex
import sys

WORKSPACE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BRAIN = os.path.realpath(os.path.expanduser("~/Documents/ObsidianVaults/Work/Zapp"))
PROTECTED_IN_WORKSPACE = (os.path.join(WORKSPACE, ".claude") + os.sep, os.path.join(WORKSPACE, "scripts") + os.sep)

SECRET_PATH_RE = re.compile(
    r"(zapapp/keys(/|\b)|(^|[\s/])\.env(\.[\w-]+)?\b|\.pem\b|\.p12\b|\.pfx\b|id_rsa|id_ed25519"
    r"|\.aws/credentials|\.aws/sso/cache|\.aws/cli/cache|AWS_SECRET_ACCESS_KEY|AWS_SESSION_TOKEN)")

AWS_GLOBAL_OPTS_WITH_VALUE = {
    "--profile", "--region", "--output", "--query", "--endpoint-url", "--color",
    "--cli-read-timeout", "--cli-connect-timeout", "--ca-bundle", "--cli-binary-format",
}

AWS_READ_PREFIXES = ("describe-", "list-", "get-", "lookup-", "search-", "batch-get-",
                     "batch-describe-", "simulate-", "validate-", "estimate-", "preview-")

AWS_ALLOWED_EXACT = {
    ("sts", "get-caller-identity"), ("sso", "login"), ("sso", "logout"),
    ("configure", "list"), ("configure", "list-profiles"),
    ("iam", "generate-credential-report"), ("iam", "generate-service-last-accessed-details"),
    ("iam", "generate-organizations-access-report"),
    ("s3", "ls"), ("cloudtrail", "lookup-events"), ("accessanalyzer", "validate-policy"),
}

AWS_DENY = {
    ("configure", "export-credentials"), ("configure", "set"), ("configure", "import"),
    ("secretsmanager", "get-secret-value"), ("secretsmanager", "batch-get-secret-value"),
    ("kms", "decrypt"), ("kms", "generate-data-key"), ("kms", "generate-data-key-without-plaintext"),
    ("kms", "generate-data-key-pair"), ("kms", "re-encrypt"),
    ("s3api", "get-object"), ("s3api", "select-object-content"),
    ("dynamodb", "get-item"), ("dynamodb", "batch-get-item"), ("dynamodb", "query"),
    ("dynamodb", "scan"), ("dynamodb", "execute-statement"), ("dynamodb", "batch-execute-statement"),
    ("rds-data", "execute-statement"), ("rds-data", "batch-execute-statement"),
    ("rds", "generate-db-auth-token"),
    ("ecr", "get-login-password"), ("ecr", "get-authorization-token"),
    ("sts", "get-session-token"), ("sts", "get-federation-token"),
    ("sso", "get-role-credentials"), ("ec2", "get-password-data"),
}
AWS_DENY_SERVICES = {"payment-cryptography-data"}

# Reads that may expose sensitive content or mint credentials: ask.
AWS_ASK = {("iam", "get-credential-report"), ("logs", "get-log-events"), ("logs", "filter-log-events"),
           ("logs", "start-query"), ("logs", "get-query-results"), ("logs", "start-live-tail"),
           ("ssm", "get-parameter"), ("ssm", "get-parameters"), ("ssm", "get-parameters-by-path"),
           ("ssm", "get-parameter-history"), ("sts", "assume-role"),
           ("appconfigdata", "get-latest-configuration"), ("appconfig", "get-hosted-configuration-version"),
           ("lambda", "get-function"), ("ec2", "get-console-output"), ("ec2", "get-console-screenshot")}


def emit(decision, reason):
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                             "permissionDecision": decision,
                                             "permissionDecisionReason": reason}}))
    sys.exit(0)


def split_segments(command):
    return [s for s in re.split(r"\|\||&&|;|\||\n|\$\(|`", command) if s.strip()]


def tokens_of(segment):
    try:
        return shlex.split(segment, posix=True)
    except ValueError:
        return segment.split()


def strip_prefix(tokens):
    wrappers = {"command", "time", "xargs", "sudo", "env", "nohup", "exec", "timeout", "watch"}
    i = 0
    while i < len(tokens):
        t = tokens[i]
        if re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", t) or t in wrappers or (t.startswith("-") and i > 0
                                                                          and tokens[i - 1] in wrappers):
            i += 1
            continue
        break
    return tokens[i:]


def positional(tokens, opts_with_value=frozenset()):
    out, skip = [], False
    for t in tokens:
        if skip:
            skip = False
            continue
        if t.startswith("-"):
            if t in opts_with_value:
                skip = True
            continue
        out.append(t)
    return out


def check_aws(args):
    pos = positional(args, AWS_GLOBAL_OPTS_WITH_VALUE)
    if not pos or "help" in pos or "--version" in args:
        return
    service = pos[0]
    op = pos[1] if len(pos) > 1 else ""
    key = (service, op)
    if service in AWS_DENY_SERVICES or key in AWS_DENY:
        emit("deny", f"aws {service} {op} reads or writes secrets/credentials/data-plane content. Not allowed for aws-master.")
    if service == "configure" and op == "get" and len(pos) > 2 and re.search(r"(secret|access_key|session_token)", pos[2], re.I):
        emit("deny", "Reading access keys / secrets from the AWS config is not allowed. Use scripts/profiles.sh.")
    if service == "ssm" and op.startswith("get-parameter") and "--with-decryption" in args:
        emit("deny", "SSM SecureString decryption is not allowed for aws-master.")
    if service == "s3" and op in {"cp", "sync", "mv", "rm", "mb", "rb", "presign"}:
        emit("ask", f"aws s3 {op} moves/changes data. Needs the user's explicit approval.")
    if key in AWS_ASK:
        emit("ask", f"aws {service} {op} may return sensitive content or mint credentials. Confirm before running.")
    if service == "configure" and op == "get":
        return
    if key in AWS_ALLOWED_EXACT or op.startswith(AWS_READ_PREFIXES):
        return
    emit("ask", f"aws {service} {op} is not a known read-only call. aws-master makes NO changes without an "
                f"approved proposal (skill change-proposal) in this conversation.")


def check_bash(command):
    if SECRET_PATH_RE.search(command):
        emit("deny", "Command touches keys/.env/private keys/AWS credential files or caches. Not allowed for aws-master.")
    for seg in split_segments(command):
        toks = strip_prefix(tokens_of(seg))
        if not toks:
            continue
        exe = os.path.basename(toks[0])
        args = toks[1:]
        if exe == "aws":
            check_aws(args)
        elif exe in {"cdk", "npx"}:
            a = args[1:] if exe == "npx" and args and args[0] in {"cdk", "aws-cdk"} else (args if exe == "cdk" else None)
            if a is not None:
                p = positional(a)
                if p and p[0] not in {"ls", "list", "diff", "synth", "doctor", "notices", "docs"}:
                    emit("ask", f"cdk {p[0]} may change infrastructure. Needs approval.")
        elif exe in {"terraform", "tofu", "terragrunt"}:
            p = positional(args)
            if p and p[0] not in {"plan", "show", "validate", "fmt", "version", "providers", "output", "graph"}:
                emit("ask", f"{exe} {p[0]} may change infrastructure. Needs approval.")
        elif exe in {"eksctl", "copilot", "sam", "pulumi", "serverless", "sls", "ecs-cli", "steampipe", "prowler"}:
            emit("ask", f"{exe} may change infrastructure or run broad scans. Needs the user's explicit approval.")
        elif exe in {"python", "python3", "node", "ruby", "perl"} and any(x in seg for x in ("boto3", "aws-sdk", "@aws-sdk")):
            emit("ask", "Calling AWS through an SDK bypasses this guard. Use the aws CLI or ask the user.")


def check_edit(path):
    if not path:
        return
    p = os.path.realpath(os.path.expanduser(path))
    if SECRET_PATH_RE.search(p):
        emit("deny", "Writing to credential/key files is not allowed for aws-master.")
    if p.startswith(PROTECTED_IN_WORKSPACE):
        emit("ask", f"Editing {path} changes the agent's guard, settings or executable scripts. Needs approval.")
    memdir = os.path.realpath(os.path.expanduser("~/.claude/projects"))
    if (p.startswith(WORKSPACE + os.sep) or p.startswith(BRAIN + os.sep) or p.startswith(memdir)
            or p.startswith("/private/tmp/") or p.startswith("/tmp/")):
        return
    emit("ask", f"Writing outside the aws-master workspace / Zapp brain ({path}). Needs approval.")


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        sys.exit(0)
    tool = data.get("tool_name", "")
    ti = data.get("tool_input", {}) or {}
    if tool == "Bash":
        check_bash(ti.get("command", ""))
    elif tool in {"Read", "Grep", "Glob"}:
        fp = ti.get("file_path") or ti.get("path") or ""
        if SECRET_PATH_RE.search(fp):
            emit("deny", "Reading keys/.env/private keys/AWS credential files is not allowed for aws-master.")
    elif tool in {"Edit", "Write", "NotebookEdit", "MultiEdit"}:
        check_edit(ti.get("file_path") or ti.get("notebook_path"))
    sys.exit(0)


if __name__ == "__main__":
    main()
