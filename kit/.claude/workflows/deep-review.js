export const meta = {
  name: 'deep-review',
  description: 'Deep review of the whole pull request for large or high-risk changes: independent reviewers with different focuses, then every finding checked by a separate agent that tries to disprove it. Optional input: a focus, e.g. "payments flow".',
}

const focus = typeof args === 'string' && args.trim() ? args.trim() : ''

const CONTEXT = `You are reviewing a pull request in this repository. You are read-only: do not edit, create or delete any file, and do not run commands that change anything.
Get the change and its contract yourself:
- The whole pull request: run .claude/hooks/track-changes.sh branch (everything on this branch since it left the base branch).
- The spec, if there is one: the path in .claude/.state/active-spec.
- The engineering standard: .claude/skills/engineering-standards/SKILL.md (sections S1-S32). Cite sections by id.
Read changed files in full and search the repository before claiming something is missing or duplicated.${focus ? `\nThe user asked for extra attention on: ${focus}.` : ''}
Report only real problems that affect correctness, security, operability or maintainability, with file and line. No style nits. Do not invent issues; an empty list is a fine answer.`

const LENSES = [
  { name: 'spec and correctness', ask: 'Every acceptance criterion implemented and tested; edge cases and failure paths; every caller, type, config and doc affected by the change updated; library APIs exist in the installed versions (S3, S12, S18, S29, S30).' },
  { name: 'tests', ask: 'Tests check behavior, can fail, are deterministic, cover each criterion and the error paths; nothing skipped, deleted, weakened or hard-coded to pass; test config and coverage not loosened (S13).' },
  { name: 'security and data', ask: 'Trace every external input to where it is used: injection, authorization on every path, secrets, logging of personal data, unsafe defaults, migrations that can lose data or cannot roll back (S14, S15, S16, S21).' },
  { name: 'design and slop', ask: 'What can be deleted or simplified; abstractions with one implementation; duplication of helpers that already exist (search for them); dead code; comments that restate code; defensive clutter; leftover debug code or placeholders (S5-S11).' },
  { name: 'operability and compatibility', ask: 'Performance on realistic data sizes, observability (logs, metrics, errors that can be diagnosed), configuration, public API and schema compatibility, rollout and rollback, docs and changelog (S17, S19, S20, S22, S26).' },
]

const FINDINGS = {
  type: 'object',
  required: ['findings'],
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        required: ['severity', 'section', 'file', 'problem', 'fix'],
        properties: {
          severity: { type: 'string', enum: ['blocker', 'major', 'minor'] },
          section: { type: 'string' },
          file: { type: 'string' },
          line: { type: 'integer' },
          problem: { type: 'string' },
          fix: { type: 'string' },
        },
      },
    },
  },
}

const VERDICT = {
  type: 'object',
  required: ['verdict', 'evidence'],
  properties: {
    verdict: { type: 'string', enum: ['confirmed', 'refuted', 'unsure'] },
    evidence: { type: 'string' },
  },
}

phase('Review')
const reviews = await pipeline(LENSES, lens =>
  agent(`${CONTEXT}\n\nYour focus: ${lens.name}. ${lens.ask}`, { label: lens.name, schema: FINDINGS }),
)

const RANK = { blocker: 0, major: 1, minor: 2 }
const seen = new Set()
const candidates = []
for (const review of reviews.filter(Boolean)) {
  for (const f of review.findings || []) {
    const key = `${f.file}:${f.line || 0}:${f.section}`
    if (seen.has(key)) continue
    seen.add(key)
    candidates.push(f)
  }
}
candidates.sort((a, b) => RANK[a.severity] - RANK[b.severity])
const toVerify = candidates.slice(0, 40)
log(`${candidates.length} findings from ${LENSES.length} reviewers; verifying ${toVerify.length}.`)

phase('Verify')
const verdicts = await pipeline(toVerify, f =>
  agent(`${CONTEXT}\n\nAnother reviewer reported this finding. Your job is to try to disprove it: read the code it points at, its callers and its tests.\n[${f.severity}] ${f.section} ${f.file}${f.line ? ':' + f.line : ''}: ${f.problem} -> ${f.fix}\nAnswer "confirmed" only if the problem is real and you can point to the lines that show it; "refuted" if the code, a test or a caller shows it is not a problem; "unsure" otherwise. Put that evidence, with file:line, in "evidence".`,
    { label: `verify ${f.file}`, schema: VERDICT }),
)

const confirmed = []
const unsure = []
toVerify.forEach((f, i) => {
  const v = verdicts[i]
  const line = `[${f.severity}] ${f.section} ${f.file}${f.line ? ':' + f.line : ''}: ${f.problem} -> ${f.fix}`
  if (v && v.verdict === 'confirmed') confirmed.push(`${line}\n    evidence: ${v.evidence}`)
  else if (!v || v.verdict === 'unsure') unsure.push(line)
})

return [
  `Deep review: ${confirmed.length} confirmed, ${unsure.length} unverified, ${toVerify.length - confirmed.length - unsure.length} refuted and dropped` +
    (candidates.length > toVerify.length ? `, ${candidates.length - toVerify.length} minor findings not verified (over the limit of 40)` : '') + '.',
  '',
  'Confirmed findings, most severe first:',
  ...(confirmed.length ? confirmed : ['None.']),
  '',
  'Not verified (check these yourself):',
  ...(unsure.length ? unsure : ['None.']),
].join('\n')
