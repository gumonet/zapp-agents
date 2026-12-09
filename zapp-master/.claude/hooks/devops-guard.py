#!/usr/bin/env python3
"""PreToolUse guard for the zapp-master DevOps agent (Zapp).

Policy (see CLAUDE.md "Safety rules"):
  - Read-only cloud/k8s commands run freely.
  - Commands that read secrets or cardholder-data stores are DENIED.
  - Anything that could change state (AWS, kubectl, helm, cdk, terraform, argocd, git push...)
    returns "ask", so the user must confirm it in the UI even in bypass mode.
  - Edits outside this workspace and the Zapp Obsidian brain also return "ask".
  - Reading the local keys folder / .env / private keys is DENIED.
"""
import json
import os
import re
import shlex
import sys

WORKSPACE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BRAIN = os.path.realpath(os.path.expanduser("~/Documents/ObsidianVaults/Work/Zapp"))
SECRET_PATH_RE = re.compile(r"(zapapp/keys(/|\b)|(^|[\s/])\.env(\.[\w-]+)?\b|\.pem\b|\.p12\b|\.pfx\b|id_rsa|id_ed25519|\.aws/credentials)")

AWS_GLOBAL_OPTS_WITH_VALUE = {
    "--profile", "--region", "--output", "--query", "--endpoint-url", "--color",
    "--cli-read-timeout", "--cli-connect-timeout", "--ca-bundle", "--cli-binary-format",
}

AWS_READ_PREFIXES = ("describe-", "list-", "get-", "lookup-", "search-", "batch-get-",
                     "batch-describe-", "simulate-", "validate-", "estimate-", "preview-")

AWS_ALLOWED_EXACT = {
    ("sts", "get-caller-identity"), ("sso", "login"), ("sso", "logout"),
    ("configure", "list"), ("configure", "list-profiles"), ("configure", "get"),
    ("configure", "export-credentials"),
    ("eks", "update-kubeconfig"),  # only edits local ~/.kube/config
    ("iam", "generate-credential-report"), ("iam", "generate-service-last-accessed-details"),
    ("s3", "ls"),
    ("ec2", "search-transit-gateway-routes"),
    ("cloudtrail", "lookup-events"),
    ("accessanalyzer", "validate-policy"),
}

# Secrets, keys and data-plane reads: never allowed for this agent.
AWS_DENY = {
    ("secretsmanager", "get-secret-value"), ("secretsmanager", "batch-get-secret-value"),
    ("kms", "decrypt"), ("kms", "generate-data-key"), ("kms", "generate-data-key-without-plaintext"),
    ("kms", "generate-data-key-pair"), ("kms", "re-encrypt"),
    ("s3api", "get-object"), ("s3api", "select-object-content"),
    ("dynamodb", "get-item"), ("dynamodb", "batch-get-item"), ("dynamodb", "query"),
    ("dynamodb", "scan"), ("dynamodb", "execute-statement"), ("dynamodb", "batch-execute-statement"),
    ("rds-data", "execute-statement"), ("rds-data", "batch-execute-statement"),
    ("rds", "generate-db-auth-token"),
    ("ecr", "get-login-password"), ("ecr", "get-authorization-token"),
}
AWS_DENY_SERVICES = {"payment-cryptography-data"}
# Commands that read data that may be sensitive but are useful: ask.
AWS_ASK = {("iam", "get-credential-report"), ("logs", "get-log-events"), ("logs", "filter-log-events"),
           ("logs", "start-query"), ("logs", "get-query-results"), ("logs", "start-live-tail"),
           ("ssm", "get-parameter"), ("ssm", "get-parameters"), ("ssm", "get-parameters-by-path"),
           ("ssm", "get-parameter-history"), ("sts", "assume-role"),
           ("appconfigdata", "get-latest-configuration"), ("appconfig", "get-hosted-configuration-version"),
           ("lambda", "get-function"), ("ec2", "get-password-data"), ("ec2", "get-console-output")}

KUBECTL_READ = {"get", "describe", "top", "api-resources", "api-versions", "explain", "version",
                "cluster-info", "auth", "events", "diff"}
KUBECTL_CONFIG_READ = {"view", "get-contexts", "current-context", "get-clusters", "use-context"}
HELM_READ = {"list", "ls", "status", "history", "show", "search", "version", "env", "repo", "template", "lint"}
ARGOCD_READ = {"app list", "app get", "app diff", "app history", "app manifests", "proj list", "proj get",
               "cluster list", "repo list", "version", "context", "account get-user-info"}
CDK_READ = {"ls", "list", "diff", "doctor", "--version", "notices", "docs"}
TERRAFORM_READ = {"plan", "show", "validate", "fmt", "version", "providers", "output", "graph", "state"}
GIT_WRITE = {"push", "commit", "reset", "rebase", "merge", "checkout", "switch", "restore", "clean",
             "stash", "tag", "branch", "cherry-pick", "revert", "am", "apply", "rm", "mv", "pull"}


def emit(decision, reason):
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                             "permissionDecision": decision,
                                             "permissionDecisionReason": reason}}))
    sys.exit(0)


def split_segments(command):
    # Rough split on shell control operators and newlines; good enough for a guard.
    return [s for s in re.split(r"\|\||&&|;|\||\n|\$\(|`", command) if s.strip()]


def tokens_of(segment):
    try:
        return shlex.split(segment, posix=True)
    except ValueError:
        return segment.split()


def strip_prefix(tokens):
    # Drop env assignments and wrappers like `command`, `time`, `xargs`, `sudo`, `env`.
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
        return None
    service = pos[0]
    op = pos[1] if len(pos) > 1 else ""
    key = (service, op)
    if service in AWS_DENY_SERVICES or key in AWS_DENY:
        emit("deny", f"aws {service} {op} reads secrets/keys/data-plane content. Not allowed for zapp-master.")
    if service == "ssm" and op.startswith("get-parameter") and "--with-decryption" in args:
        emit("deny", "SSM SecureString decryption is not allowed for zapp-master.")
    if service == "s3" and op in {"cp", "sync", "mv", "rm", "mb", "rb", "presign"}:
        emit("ask", f"aws s3 {op} moves/changes data. Needs the user's explicit approval.")
    if key in AWS_ASK:
        emit("ask", f"aws {service} {op} may return sensitive content. Confirm before running.")
    if key in AWS_ALLOWED_EXACT or op.startswith(AWS_READ_PREFIXES):
        return None
    emit("ask", f"aws {service} {op} is not a known read-only call. zapp-master makes NO changes "
                f"without the user's explicit approval in this conversation.")


def check_simple(tool, args, read_set, label):
    pos = positional(args)
    if not pos:
        return None
    if tool == "kubectl":
        if pos[0] == "config" and len(pos) > 1 and pos[1] in KUBECTL_CONFIG_READ:
            return None
        if pos[0] in {"get", "describe"} and any(p.startswith("secret") for p in pos[1:]):
            emit("deny", "Reading Kubernetes Secrets is not allowed for zapp-master.")
        if pos[0] == "logs":
            emit("ask", "kubectl logs may expose sensitive data. Confirm before running.")
    if tool == "argocd":
        joined = " ".join(pos[:2])
        if joined in read_set or pos[0] in read_set:
            return None
        emit("ask", f"argocd {joined} may change state. Needs the user's explicit approval.")
    if pos[0] in read_set:
        if tool == "terraform" and pos[0] == "state" and len(pos) > 1 and pos[1] not in {"list", "show", "pull"}:
            emit("ask", "terraform state mutation. Needs approval.")
        return None
    emit("ask", f"{label} {pos[0]} may change state. zapp-master makes NO changes without the user's approval.")


def check_bash(command):
    if SECRET_PATH_RE.search(command):
        emit("deny", "Command touches keys/.env/private-key/credential files. Not allowed for zapp-master.")
    for seg in split_segments(command):
        toks = strip_prefix(tokens_of(seg))
        if not toks:
            continue
        exe = os.path.basename(toks[0])
        args = toks[1:]
        if exe == "aws":
            check_aws(args)
        elif exe == "kubectl":
            check_simple("kubectl", args, KUBECTL_READ, "kubectl")
        elif exe == "helm":
            check_simple("helm", args, HELM_READ, "helm")
        elif exe == "argocd":
            check_simple("argocd", args, ARGOCD_READ, "argocd")
        elif exe in {"cdk", "npx"}:
            a = args[1:] if exe == "npx" and args and args[0] in {"cdk", "aws-cdk"} else (args if exe == "cdk" else None)
            if a is not None:
                check_simple("cdk", a, CDK_READ, "cdk")
        elif exe in {"terraform", "tofu", "terragrunt"}:
            check_simple("terraform", args, TERRAFORM_READ, exe)
        elif exe in {"eksctl", "copilot", "sam", "pulumi", "serverless", "sls", "ecs-cli"}:
            emit("ask", f"{exe} can change infrastructure. Needs the user's explicit approval.")
        elif exe == "docker" and args and args[0] in {"push", "login"}:
            emit("ask", f"docker {args[0]} publishes or authenticates. Needs the user's explicit approval.")
        elif exe == "gh":
            pos = positional(args)
            if len(pos) > 1 and (pos[0], pos[1]) in {("pr", "merge"), ("pr", "close"), ("workflow", "run"),
                                                      ("run", "rerun"), ("run", "cancel"), ("release", "create"),
                                                      ("secret", "set"), ("secret", "delete"), ("repo", "delete")}:
                emit("ask", f"gh {pos[0]} {pos[1]} changes GitHub state. Needs the user's explicit approval.")
        elif exe == "git":
            pos = positional(args, {"-C", "-c"})
            if pos and pos[0] in GIT_WRITE:
                emit("ask", f"git {pos[0]} changes a repository. Needs the user's explicit approval.")


def check_edit(path):
    if not path:
        return
    p = os.path.realpath(os.path.expanduser(path))
    memdir = os.path.realpath(os.path.expanduser("~/.claude/projects"))
    if p.startswith(WORKSPACE + os.sep) or p.startswith(BRAIN + os.sep) or p.startswith(memdir) or p.startswith("/private/tmp/") or p.startswith("/tmp/"):
        return
    emit("ask", f"Writing outside the zapp-master workspace / Zapp brain ({path}). Project repos in ~/Projects/zapapp "
                f"are edited only when the user asks for that change.")


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        sys.exit(0)
    tool = data.get("tool_name", "")
    ti = data.get("tool_input", {}) or {}
    if tool == "Bash":
        check_bash(ti.get("command", ""))
    elif tool == "Read":
        fp = ti.get("file_path", "")
        if SECRET_PATH_RE.search(fp):
            emit("deny", "Reading keys/.env/private-key/credential files is not allowed for zapp-master.")
    elif tool in {"Edit", "Write", "NotebookEdit", "MultiEdit"}:
        check_edit(ti.get("file_path") or ti.get("notebook_path"))
    sys.exit(0)


if __name__ == "__main__":
    main()
