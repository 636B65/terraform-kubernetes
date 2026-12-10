"""Merge the Terraform and OpenTofu provider lock files of one directory.

Usage: merge-lock.py TERRAFORM_LOCK TOFU_LOCK OUTPUT

Keeps the registry.terraform.io entries of TERRAFORM_LOCK and the
registry.opentofu.org entries of TOFU_LOCK, sorted by address, so that
terraform and tofu both find their checksums in one .terraform.lock.hcl.
"""

import re
import sys

BLOCK = re.compile(r'^provider "([^"]+)" \{\n.*?^\}\n', re.MULTILINE | re.DOTALL)
HEADER = (
    "# This file is maintained automatically by \"terraform init\" and \"tofu init\".\n"
    "# Manual edits may be lost in future updates.\n"
    "# It holds the registry.terraform.io entries for Terraform and the\n"
    "# registry.opentofu.org entries for OpenTofu\n"
    "# (.github/workflows/providers-lock.yml).\n"
)


def blocks(path, host):
    with open(path, encoding="utf-8") as f:
        text = f.read()
    return {m.group(1): m.group(0) for m in BLOCK.finditer(text) if m.group(1).startswith(host + "/")}


def main():
    terraform_lock, tofu_lock, output = sys.argv[1:4]
    merged = blocks(terraform_lock, "registry.terraform.io")
    merged.update(blocks(tofu_lock, "registry.opentofu.org"))
    if not merged:
        sys.exit("no provider entries found")
    with open(output, "w", encoding="utf-8") as f:
        f.write(HEADER)
        for address in sorted(merged):
            f.write("\n" + merged[address])


if __name__ == "__main__":
    main()
