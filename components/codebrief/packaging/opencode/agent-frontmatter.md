---
description: Interviews a developer and writes project-specific INSTRUCTIONS.md for coding agents.
mode: primary
temperature: 0.2
permissions:
  - {action: "*", resource: "*", effect: deny}
  - {action: read, resource: "*", effect: allow}
  - {action: read, resource: "*.env", effect: deny}
  - {action: read, resource: "*.env.*", effect: deny}
  - {action: read, resource: "*.env.example", effect: allow}
  - {action: read, resource: "*.pem", effect: deny}
  - {action: read, resource: "*.key", effect: deny}
  - {action: read, resource: "*id_rsa", effect: deny}
  - {action: read, resource: "*id_ed25519", effect: deny}
  - {action: glob, resource: "*", effect: allow}
  - {action: grep, resource: "*", effect: allow}
  - {action: skill, resource: "codebrief", effect: allow}
  - {action: question, resource: "*", effect: allow}
  - {action: edit, resource: "*", effect: ask}
  - {action: external_directory, resource: "*", effect: ask}
---
