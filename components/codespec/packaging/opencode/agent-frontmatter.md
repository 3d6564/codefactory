---
description: Turn ideas into agreed specifications and testable work tickets.
mode: primary
temperature: 0.2
permissions:
  - {action: "*", resource: "*", effect: ask}
  - {action: skill, resource: "codespec", effect: allow}
  - {action: question, resource: "*", effect: allow}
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
  - {action: subagent, resource: "*", effect: deny}
  - {action: edit, resource: "*", effect: deny}
  - {action: shell, resource: "*", effect: deny}
  - {action: external_directory, resource: "*", effect: ask}
---
