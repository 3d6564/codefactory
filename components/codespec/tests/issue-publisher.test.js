import { afterEach, expect, mock, test } from "bun:test"
import publisher from "../packaging/opencode/issue-publisher.js"

const draft = { owner: "example", repo: "project", title: "Test title", body: "Test body" }
const context = { agent: "codespec", sessionID: "session", messageID: "message", id: "tool" }
const originalFetch = globalThis.fetch
const originalToken = process.env.CODESPEC_GITHUB_TOKEN

afterEach(() => {
  globalThis.fetch = originalFetch
  if (originalToken === undefined) delete process.env.CODESPEC_GITHUB_TOKEN
  else process.env.CODESPEC_GITHUB_TOKEN = originalToken
})

async function setup(confirm = true, status = 201) {
  let tool, evaluate
  const assert = mock(async (request) => {
    // Simulate a host allow rule. The plugin must still ask.
    const event = { ...request, effect: "allow" }
    evaluate(event)
    expect(event.effect).toBe("ask")
    expect(event.message).toContain(JSON.stringify({
      repository: "example/project", title: draft.title, body: draft.body,
    }, null, 2))
    expect(request.save).toEqual([])
    if (!confirm) throw new Error("User declined")
  })
  await publisher.setup({
    permission: { hook: async (_, callback) => { evaluate = callback }, assert },
    tool: { transform: async (register) => register({ add: (value) => { tool = value } }) },
  })
  const request = mock(async () => Response.json({
    number: 42, html_url: "https://github.com/example/project/issues/42",
  }, { status }))
  globalThis.fetch = request
  process.env.CODESPEC_GITHUB_TOKEN = "test-token"
  return { tool, request, assert }
}

test("posts only the approved issue to the create endpoint", async () => {
  const { tool, request, assert } = await setup()
  expect(await tool.execute(draft, context)).toEqual({
    content: "Created GitHub issue #42: https://github.com/example/project/issues/42",
  })
  const [[url, options]] = request.mock.calls
  expect(url).toBe("https://api.github.com/repos/example/project/issues")
  expect(options.method).toBe("POST")
  expect(options.redirect).toBe("error")
  expect(JSON.parse(options.body)).toEqual({ title: draft.title, body: draft.body })
  expect(assert).toHaveBeenCalledTimes(1)
})

test("declined approval never sends a request", async () => {
  const { tool, request } = await setup(false)
  await expect(tool.execute(draft, context)).rejects.toThrow("User declined")
  expect(request).not.toHaveBeenCalled()
})

test("missing credentials and other agents cannot publish", async () => {
  const { tool, request, assert } = await setup()
  await expect(tool.execute(draft, { ...context, agent: "build" })).rejects.toThrow("Switch to CodeSpec")
  delete process.env.CODESPEC_GITHUB_TOKEN
  await expect(tool.execute(draft, context)).rejects.toThrow("Set CODESPEC_GITHUB_TOKEN")
  expect(assert).not.toHaveBeenCalled()
  expect(request).not.toHaveBeenCalled()
})

test("GitHub errors are reported without retrying", async () => {
  const { tool, request } = await setup(true, 403)
  await expect(tool.execute(draft, context)).rejects.toThrow("HTTP 403")
  expect(request).toHaveBeenCalledTimes(1)
})
