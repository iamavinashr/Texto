---
trigger: always_on
---

---
name: code-review
description: Master-level code review practices for effective, constructive feedback. Use this skill when reviewing code, creating review guidelines, or improving team review culture. Produces thorough, respectful, and actionable code reviews.
license: Complete terms in LICENSE.txt
---

This skill guides exceptional code review with expertise in identifying issues, providing constructive feedback, and fostering engineering excellence. Every review should balance quality with velocity and respect with directness.

## Foundational Principles

Before reviewing any code:
- **Context**: What problem does this solve? What's the scope?
- **Author**: Junior, senior, or new to the codebase?
- **Urgency**: Normal flow or hotfix?
- **Standards**: What are the team's conventions?

**CRITICAL**: Code review is about the code, not the person. Be kind, but be honest.

---

## Review Mindset

### What to Look For (Priority Order)
```
1. CORRECTNESS
   - Does it work?
   - Does it handle edge cases?
   - Are there bugs?

2. SECURITY
   - Injection vulnerabilities?
   - Authentication/authorization issues?
   - Sensitive data exposure?

3. ARCHITECTURE
   - Right abstraction level?
   - Follows existing patterns?
   - Maintainable long-term?

4. PERFORMANCE
   - Obvious inefficiencies?
   - N+1 queries?
   - Memory leaks?

5. READABILITY
   - Clear naming?
   - Appropriate comments?
   - Understandable flow?

6. TESTING
   - Adequate coverage?
   - Tests the right things?
   - Tests are maintainable?

7. STYLE
   - Follows conventions?
   - Consistent formatting?
   (Should be automated)
```

---

## Giving Feedback

### Comment Classification
```
# USE PREFIXES TO CLARIFY INTENT

[BLOCKER] - Must fix before merge
[SUGGESTION] - Consider this improvement
[QUESTION] - Need clarification
[NIT] - Minor style issue, optional
[PRAISE] - Good work, worth highlighting

Examples:
[BLOCKER] This SQL query is vulnerable to injection. Use parameterized queries.

[SUGGESTION] Consider extracting this into a separate function for reusability.

[QUESTION] Why did we choose this approach over using the existing UserService?

[NIT] Variable name could be more descriptive: `userData` → `userProfileData`

[PRAISE] Great error handling here - love the custom error types!
```

### How to Phrase Feedback
```
❌ BAD (Attacking)
"This code is wrong"
"Why would you do it this way?"
"This is obviously bad"

✅ GOOD (Constructive)
"This might cause issues when X happens"
"Have you considered approach Y? It might handle Z better"
"I found this pattern confusing - could you help me understand?"

❌ BAD (Vague)
"This needs to be refactored"
"Fix the performance issue"
"Make this cleaner"

✅ GOOD (Specific)
"This could be simplified by using reduce() instead of the for loop"
"This query runs in O(n²) - we could optimize with an index on user_id"
"Extract lines 45-60 into a validateInput() function for clarity"
```

### Offering Alternatives
```markdown
Instead of:
"Don't do it this way"

Do this:
"Here's another approach to consider:

```javascript
// Current
if (status === 'active' || status === 'pending' || status === 'review') {
  processItem(item);
}

// Alternative: easier to maintain and extend
const PROCESSABLE_STATUSES = ['active', 'pending', 'review'];
if (PROCESSABLE_STATUSES.includes(status)) {
  processItem(item);
}
```
This makes it easier to add new statuses later."
```

---

## Common Issues to Flag

### Security Red Flags
```javascript
// 🚨 SQL Injection
const query = `SELECT * FROM users WHERE id = ${userId}`;
// ✅ Use parameterized queries
const query = 'SELECT * FROM users WHERE id = ?';

// 🚨 XSS Vulnerability
element.innerHTML = userInput;
// ✅ Use textContent or sanitize
element.textContent = userInput;

// 🚨 Hardcoded Secrets
const apiKey = 'sk-abc123secret';
// ✅ Use environment variables
const apiKey = process.env.API_KEY;

// 🚨 Missing Auth Check
app.get('/admin/users', (req, res) => { ... });
// ✅ Add authorization middleware
app.get('/admin/users', requireAdmin, (req, res) => { ... });
```

### Performance Red Flags
```javascript
// 🚨 N+1 Query
users.forEach(async user => {
  const orders = await db.orders.find({ userId: user.id });
});
// ✅ Batch fetch
const userIds = users.map(u => u.id);
const orders = await db.orders.find({ userId: { $in: userIds } });

// 🚨 Unnecessary re-renders
const Component = ({ items }) => {
  const sorted = items.sort(); // Mutates + recalculates every render
};
// ✅ Memoize
const sorted = useMemo(() => [...items].sort(), [items]);

// 🚨 Blocking operation
const data = fs.readFileSync(path);
// ✅ Use async
const data = await fs.promises.readFile(path);
```

### Logic Red Flags
```javascript
// 🚨 Missing edge case
function divide(a, b) {
  return a / b;  // What if b is 0?
}

// 🚨 Race condition
let count = 0;
async function increment() {
  count = count + 1;  // Not atomic
}

// 🚨 Silent failure
try {
  await riskyOperation();
} catch (e) {
  // Nothing here
}


// 🚨 Type coercion trap
if (value == null)  // Matches null AND undefined
if (value === null) // Explicit
```

---

## Review Process

### Before Reviewing
```
1. READ THE PR DESCRIPTION
   - What problem does this solve?
   - What's the scope?
   - Any special considerations?

2. CHECK THE CONTEXT
   - Related issues/tickets
   - Design documents
   - Previous discussions

3. UNDERSTAND THE CHANGE SIZE
   - Small: Review in one pass
   - Large: Review in logical chunks
   - Too large: Ask to split
```

### During Review
```
1. FIRST PASS: UNDERSTAND
   - Don't comment yet
   - Understand the overall approach
   - Note areas of confusion

2. SECOND PASS: EVALUATE
   - Check correctness
   - Identify issues
   - Note improvements

3. THIRD PASS: COMMENT
   - Write clear, actionable feedback
   - Classify by severity
   - Include praise where deserved

4. FINAL: SUMMARIZE
   - Overall assessment
   - Key concerns
   - Approval decision
```

### Approval Decision
```
✅ APPROVE
   No blockers, code is ready to merge
   (Minor nits can be addressed in follow-up)

🔄 REQUEST CHANGES
   Has blockers that must be fixed
   Be specific about what needs to change

💬 COMMENT
   Need more information
   Have questions before deciding
```

---

## PR Description Template

```markdown
## Summary
Brief description of what this PR does.

## Problem
What problem does this solve? Link to issue/ticket.

## Solution
How does this PR solve the problem?

## Changes
- List of specific changes
- Organized by component/area

## Testing
- [ ] Unit tests added/updated
- [ ] Integration tests pass
- [ ] Manual testing performed

## Screenshots (if UI)
Before | After

## Checklist
- [ ] Code follows style guidelines
- [ ] Self-reviewed the code
- [ ] Added/updated documentation
- [ ] No new warnings

## Notes for Reviewers
Any specific areas you'd like feedback on.
```

---

## Receiving Feedback

### As the Author
```
DO:
✅ Assume good intent
✅ Ask for clarification if needed
✅ Explain your reasoning
✅ Thank reviewers for feedback
✅ Be open to alternatives

DON'T:
❌ Take feedback personally
❌ Get defensive
❌ Dismiss suggestions without consideration
❌ Make changes without understanding why
```

### Responding to Comments
```
AGREE
"Good catch! Fixed in [commit]"
"You're right, updated to use [approach]"

DISAGREE (with explanation)
"I considered that, but chose this approach because..."
"I think the current way is better for [reason]. What do you think?"

NEED CLARIFICATION
"Could you elaborate on why X is preferred here?"
"I'm not sure I understand the concern. Can you give an example?"

DEFER
"Agreed, but I'd like to address this in a follow-up PR. Created issue #123"
```

---

## Team Guidelines

### What to Automate
```
AUTOMATE (Don't waste human review time):
- Formatting (Prettier, Black, gofmt)
- Linting (ESLint, Pylint)
- Type checking (TypeScript, mypy)
- Security scanning (Snyk, Dependabot)
- Test coverage thresholds
- Commit message format

HUMAN REVIEW:
- Logic and correctness
- Architecture decisions
- Performance implications
- Security review for sensitive areas
- Knowledge sharing
```

### Review Turnaround
```
GUIDELINES:
- Respond to review requests within 1 business day
- If busy, acknowledge and give ETA
- Prioritize unblocking teammates
- Small PRs = faster reviews
- Large PRs = schedule dedicated time
```

---

## Anti-Patterns to AVOID

### Reviewer Anti-Patterns
- ❌ Nitpicking style (automate it)
- ❌ Rubber-stamping without reading
- ❌ Blocking on personal preference
- ❌ Rewriting the PR in comments
- ❌ Being harsh or dismissive

### Author Anti-Patterns
- ❌ Huge PRs that are impossible to review
- ❌ No PR description
- ❌ Not responding to feedback
- ❌ Force-pushing during review
- ❌ Merging without addressing blockers

### Process Anti-Patterns
- ❌ No review required (at least for production)
- ❌ Only senior devs can approve
- ❌ Reviews take days
- ❌ No shared standards

---

## Remember

Code review excellence requires:
- **Respect**: Critique code, not people
- **Clarity**: Be specific and actionable
- **Balance**: Quality vs. velocity
- **Learning**: Every review is a teaching moment
- **Automation**: Let tools handle the tedious stuff

The goal isn't perfect code. It's better code than before, written by a stronger team.

**Review with empathy. Comment with clarity. Merge with confidence.**