import { execFile } from "node:child_process"
import { promisify } from "node:util"

const run = promisify(execFile)
const createIssue = "codespec_create_github_issue"
const repositoryFields = {
  owner: { type: "string", pattern: "^[A-Za-z0-9][A-Za-z0-9-]*$" },
  repo: { type: "string", pattern: "^[A-Za-z0-9_.-]+$" },
}

/** Run a fixed GitHub CLI request, with an optional JSON body on standard input. */
async function github(args, signal, payload) {
  try {
    const request = run("gh", ["api", "--hostname", "github.com", ...args], {
      env: { ...process.env, GH_PROMPT_DISABLED: "1" },
      signal,
      timeout: 30_000,
      maxBuffer: 1024 * 1024,
    })
    // A child that exits early can close the pipe before execFile reports its error.
    request.child.stdin.on("error", () => request.child.kill())
    request.child.stdin.end(payload)
    const { stdout } = await request
    return stdout
  } catch (error) {
    if (error.code === "ENOENT") throw new Error("Install GitHub CLI on the OpenCode service PATH.")
    if (/gh auth login|HTTP 401/i.test(error.stderr ?? "")) {
      throw new Error("Sign in with gh auth login --hostname github.com in the OpenCode service account.")
    }
    throw new Error("GitHub CLI did not confirm the request. Check repository access and look for any created issue before retrying.")
  }
}

export default {
  id: "codefactory-codespec-github",
  async setup(ctx) {
    await ctx.permission.hook("evaluate", (event) => {
      if (event.action !== createIssue) return
      event.effect = "ask"
      event.message = `Create this GitHub issue?\n${JSON.stringify(event.metadata, null, 2)}`
    })
    await ctx.tool.transform((editor) => {
      function add(name, description, fields, execute) {
        editor.add({
          name,
          description,
          options: { codemode: false },
          input: {
            type: "object",
            properties: { ...repositoryFields, ...fields },
            required: ["owner", "repo", ...Object.keys(fields)],
            additionalProperties: false,
          },
          async execute({ owner, repo, ...input }, context) {
            if (context.agent !== "codespec") throw new Error("Switch to CodeSpec to use its GitHub tools.")
            if (!/^[A-Za-z0-9][A-Za-z0-9-]*$/.test(owner) ||
                !/^[A-Za-z0-9_.-]+$/.test(repo) || repo === "." || repo === "..") {
              throw new Error("Enter a valid GitHub owner and repository name.")
            }
            return { content: await execute(`${owner}/${repo}`, input, context) }
          },
        })
      }

      add("codespec_read_github_file", "Read a file at the default branch of a GitHub repository.",
        { path: { type: "string", minLength: 1 } }, async (repository, { path }, context) => {
          const segments = path.split("/")
          if (segments.some((segment) => !segment || segment === "." || segment === "..")) {
            throw new Error("Enter a path relative to the repository root.")
          }
          const endpoint = `repos/${repository}/contents/${segments.map(encodeURIComponent).join("/")}`
          return github(["--method", "GET", "--header", "Accept: application/vnd.github.raw+json", endpoint], context.signal)
        })

      for (const [kind, endpoint] of [["issue", "issues"], ["pull_request", "pulls"]]) {
        add(`codespec_read_github_${kind}`, `Read a GitHub ${kind.replace("_", " ")} by number.`,
          { number: { type: "integer", minimum: 1 } }, async (repository, { number }, context) => {
            if (!Number.isSafeInteger(number) || number < 1) throw new Error("Enter a positive GitHub item number.")
            return github(["--method", "GET", `repos/${repository}/${endpoint}/${number}`], context.signal)
          })
      }

      add(createIssue, "Create one GitHub issue after the user approves the exact draft.",
        { title: { type: "string", minLength: 1 }, body: { type: "string" } },
        async (repository, { title, body }, context) => {
          await ctx.permission.assert({
            sessionID: context.sessionID,
            agent: context.agent,
            source: { type: "tool", messageID: context.messageID, id: context.id },
            action: createIssue,
            resources: [`${repository}: ${crypto.randomUUID()}`],
            save: [],
            metadata: { repository, title, body },
          })
          const output = await github([
            "--method", "POST", `repos/${repository}/issues`,
            "--input", "-",
          ], context.signal, JSON.stringify({ title, body }))
          try {
            const issue = JSON.parse(output)
            return `Created GitHub issue #${issue.number}: ${issue.html_url}`
          } catch {
            return `GitHub accepted the request in ${repository}, but its response could not be read. Look up the issue before retrying.`
          }
        })
    })
  },
}
