const action = "codespec_create_github_issue"

export default {
  id: "codefactory-codespec-github",
  async setup(ctx) {
    await ctx.permission.hook("evaluate", (event) => {
      if (event.action !== action) return
      event.effect = "ask"
      event.message = `Create this GitHub issue?\n${JSON.stringify(event.metadata, null, 2)}`
    })
    await ctx.tool.transform((editor) => {
      editor.add({
        name: action,
        description: "Create one GitHub issue after the user approves the exact draft.",
        options: { codemode: false },
        input: {
          type: "object",
          properties: {
            owner: { type: "string", pattern: "^[A-Za-z0-9][A-Za-z0-9-]*$" },
            repo: { type: "string", pattern: "^[A-Za-z0-9_.-]+$" },
            title: { type: "string", minLength: 1 },
            body: { type: "string" },
          },
          required: ["owner", "repo", "title", "body"],
          additionalProperties: false,
        },
        async execute({ owner, repo, title, body }, context) {
          if (context.agent !== "codespec") throw new Error("Switch to CodeSpec to publish this issue.")
          if (repo === "." || repo === "..") throw new Error("Enter a GitHub repository name.")
          const token = process.env.CODESPEC_GITHUB_TOKEN
          if (!token) throw new Error("Set CODESPEC_GITHUB_TOKEN in the OpenCode service environment.")

          const repository = `${encodeURIComponent(owner)}/${encodeURIComponent(repo)}`
          // Keep a previous tool approval from matching this creation request.
          await ctx.permission.assert({
            sessionID: context.sessionID,
            agent: context.agent,
            source: { type: "tool", messageID: context.messageID, id: context.id },
            action,
            resources: [`${repository}: ${crypto.randomUUID()}`],
            save: [],
            metadata: { repository, title, body },
          })

          let response
          try {
            response = await fetch(`https://api.github.com/repos/${repository}/issues`, {
              method: "POST",
              headers: {
                Authorization: `Bearer ${token}`,
                Accept: "application/vnd.github+json",
                "Content-Type": "application/json",
              },
              body: JSON.stringify({ title, body }),
              redirect: "error",
              signal: context.signal,
            })
          } catch {
            throw new Error("GitHub did not confirm issue creation. Check the repository for the issue before retrying.")
          }
          if (response.status !== 201) {
            throw new Error(`GitHub did not confirm issue creation (HTTP ${response.status}). Check the repository for the issue and verify token permissions before retrying.`)
          }
          try {
            const issue = await response.json()
            return { content: `Created GitHub issue #${issue.number}: ${issue.html_url}` }
          } catch {
            return { content: `GitHub confirmed issue creation in ${repository} but its response could not be read. Look up the issue before retrying.` }
          }
        },
      })
    })
  },
}
