---
description: Implement code changes using CodeBrief project instructions.
mode: primary
temperature: 0.2
permissions:
  - {action: "*", resource: "*", effect: ask}
  - {action: skill, resource: "codewriter", effect: allow}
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
  - {action: external_directory, resource: "*", effect: ask}
---
