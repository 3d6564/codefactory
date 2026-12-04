---
description: Turn ideas into agreed specifications and testable work tickets.
mode: primary
temperature: 0.2
permission:
  "*": ask
  question: allow
  read:
    "*": allow
    "*.env": deny
    "*.env.*": deny
    "*.env.example": allow
    "**/*.pem": deny
    "**/*.key": deny
    "**/id_rsa": deny
    "**/id_ed25519": deny
  glob: allow
  grep: allow
  list: allow
  task: deny
  edit: ask
  bash: ask
  webfetch: ask
  websearch: ask
  external_directory: ask
---
