import { afterAll, beforeAll, expect, test } from "bun:test"
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import publisher from "../packaging/opencode/issue-publisher.js"

const repo = { owner: "example", repo: "project" }
const draft = { ...repo, title: "Test title", body: "@test\n--method DELETE" }
const context = { agent: "codespec", sessionID: "session", messageID: "message", id: "tool" }
const action = "codespec_create_github_issue"
const path = process.env.PATH
let root, calls

beforeAll(() => {
  root = mkdtempSync(join(tmpdir(), "codespec-gh-test-"))
  calls = join(root, "calls")
  process.env.PATH = `${root}:${path}`
  writeFileSync(join(root, "gh"), `#!/bin/sh
printf '%s\\0' "$@" >> '${calls}'
cat > '${calls}.stdin'
case "$*" in
  *issues/401*) echo 'HTTP 401' >&2; exit 1 ;;
  *issues/403*) echo 'HTTP 403' >&2; exit 1 ;;
esac
printf '%s\\n' '{"number":42,"html_url":"https://github.com/example/project/issues/42"}'
`, { mode: 0o700 })
})

afterAll(() => {
  process.env.PATH = path
  rmSync(root, { recursive: true })
})

async function setup(confirm = true) {
  writeFileSync(calls, "")
  const tools = new Map()
  let evaluate
  await publisher.setup({
    permission: {
      hook: async (_, callback) => { evaluate = callback },
      assert: async (request) => {
        const event = { ...request, effect: "allow" }
        evaluate(event)
        expect(event.effect).toBe("ask")
        expect(event.message).toContain(JSON.stringify({
          repository: "example/project", title: draft.title, body: draft.body,
        }, null, 2))
        expect(request.save).toEqual([])
        if (!confirm) throw new Error("User declined")
      },
    },
    tool: { transform: async (register) => register({ add: (tool) => tools.set(tool.name, tool) }) },
  })
  return tools
}

test("reads files, issues, and pull requests with fixed GET commands", async () => {
  const tools = await setup()
  for (const [kind, input, endpoint] of [
    ["file", { path: "docs/my file.md" }, "contents/docs/my%20file.md"],
    ["issue", { number: 3 }, "issues/3"],
    ["pull_request", { number: 4 }, "pulls/4"],
  ]) {
    await tools.get(`codespec_read_github_${kind}`).execute({ ...repo, ...input }, context)
    expect(readFileSync(calls, "utf8").split("\0")).toContain(`repos/example/project/${endpoint}`)
  }
  expect(readFileSync(calls, "utf8").match(/\0GET\0/g)).toHaveLength(3)
  expect(tools.size).toBe(4)
})

test("sends the exact approved issue through stdin, not process arguments", async () => {
  const tools = await setup()
  expect(await tools.get(action).execute(draft, context)).toEqual({
    content: "Created GitHub issue #42: https://github.com/example/project/issues/42",
  })
  expect(readFileSync(calls, "utf8").split("\0").slice(0, -1)).toEqual([
    "api", "--hostname", "github.com", "--method", "POST", "repos/example/project/issues",
    "--input", "-",
  ])
  expect(JSON.parse(readFileSync(`${calls}.stdin`, "utf8"))).toEqual({
    title: draft.title, body: draft.body,
  })
})

test("declines publication, other agents, and invalid paths before calling gh", async () => {
  const tools = await setup(false)
  await expect(tools.get(action).execute(draft, context)).rejects.toThrow("User declined")
  await expect(tools.get(action).execute(draft, { ...context, agent: "build" })).rejects.toThrow("Switch to CodeSpec")
  await expect(tools.get("codespec_read_github_file").execute({ ...repo, path: "../README.md" }, context))
    .rejects.toThrow("relative to the repository root")
  expect(readFileSync(calls, "utf8")).toBe("")
})

test("reports authentication and request failures", async () => {
  const tool = (await setup()).get("codespec_read_github_issue")
  await expect(tool.execute({ ...repo, number: 401 }, context)).rejects.toThrow("gh auth login")
  await expect(tool.execute({ ...repo, number: 403 }, context)).rejects.toThrow("Check repository access")
})
