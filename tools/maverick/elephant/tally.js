// Elephant Protocol failure tally.
// Reads the last N days of CI Suite runs, pulls every failed job, and groups the failures by
// signature, using the same title extraction as the flaky test reporter. Writes a report to the
// job summary (table plus pie chart) and returns the raw data. Read only: it never touches the repo,
// issues or other runs.

import { extractDetails } from '../../pull_request_hooks/rerunFlakyTests.js';

const WORKFLOW_NAME = 'CI Suite';

// Jobs whose logs carry unit test output that extractDetails understands
const TEST_JOBS = ['Integration Tests', 'Alternate Tests'];

// Summary jobs that only fail because something else did; counting them would double up
const IGNORED_JOBS = ['Completion Gate'];

// extractDetails only reads unit test groups. A runtime during startup kills the run before any
// test, so pull the first runtime line out ourselves.
function startupRuntime(log) {
  const match = log.match(/Runtime in (?<file>[^,\n]+),\d+: (?<message>[^\n]+)/);
  if (!match) return null;
  const message = match.groups.message.replace(/\[0x[0-9a-f]+\]|\d+/gi, '#').slice(0, 90);
  return `Runtime: ${match.groups.file.trim()}: ${message}`;
}

export async function tallyFailures({ github, context, core, days = 7 }) {
  const since = new Date(Date.now() - days * 24 * 60 * 60 * 1000);
  const { owner, repo } = context.repo;

  const runs = await github.paginate(
    github.rest.actions.listWorkflowRunsForRepo,
    { owner, repo, created: `>=${since.toISOString().slice(0, 10)}`, per_page: 100 },
    (response) => response.data,
  );
  const ciRuns = runs.filter((run) => run.name === WORKFLOW_NAME);

  const signatures = new Map();
  let failedAttempts = 0;

  for (const run of ciRuns) {
    for (let attempt = 1; attempt <= run.run_attempt; attempt++) {
      const jobs = await github.paginate(
        github.rest.actions.listJobsForWorkflowRunAttempt,
        { owner, repo, run_id: run.id, attempt_number: attempt },
        (response) => response.data,
      );
      const failed = jobs.filter((job) => job.conclusion === 'failure');
      if (!failed.length) continue;
      failedAttempts++;

      // A failure is a flake if a later attempt of the same run went green
      const passedOnRetry = attempt < run.run_attempt && run.conclusion === 'success';

      // One broken change fails every map job at once; count each cause once per run attempt
      const seenThisAttempt = new Set();
      for (const job of failed) {
        if (IGNORED_JOBS.some((name) => job.name.startsWith(name))) continue;
        let title = `Job failed: ${job.name.replace(/\s*\(.*\)$/, '')}`;
        if (TEST_JOBS.some((name) => job.name.startsWith(name))) {
          try {
            const { data: log } = await github.rest.actions.downloadJobLogsForWorkflowRun({
              owner,
              repo,
              job_id: job.id,
            });
            const details = extractDetails(log);
            title = details.title === 'Flaky test failure with no obvious source'
              ? startupRuntime(log) || 'Test failure with no obvious source'
              : details.title;
            title = title.replace(/^Flaky (test |hard delete)/, (m) =>
              m.startsWith('Flaky hard') ? 'Hard delete' : 'Test ',
            );
          } catch (error) {
            title = `${title} (log unavailable)`;
          }
        }

        if (seenThisAttempt.has(title)) {
          signatures.get(title).jobs++;
          continue;
        }
        seenThisAttempt.add(title);
        const entry = signatures.get(title) || { title, count: 0, jobs: 1, flaked: 0, branches: new Set(), example: '' };
        entry.count++;
        if (passedOnRetry) entry.flaked++;
        entry.branches.add(run.head_branch);
        entry.example ||= job.html_url;
        signatures.set(title, entry);
      }
    }
  }

  const sorted = [...signatures.values()].sort((a, b) => b.count - a.count);
  const total = sorted.reduce((sum, entry) => sum + entry.count, 0);

  const pie = ['```mermaid', `pie showData title CI failures, last ${days} days`]
    .concat(sorted.slice(0, 12).map((entry) => `    "${entry.title.replace(/"/g, "'").slice(0, 60)}" : ${entry.count}`))
    .concat(sorted.length > 12 ? [`    "Everything else" : ${sorted.slice(12).reduce((s, e) => s + e.count, 0)}`] : [])
    .concat(['```']);

  await core.summary
    .addHeading(`Elephant tally: ${total} failures across ${failedAttempts} failed attempts of ${ciRuns.length} CI runs`, 2)
    .addRaw(`Window: last ${days} days, since ${since.toISOString().slice(0, 10)}.\n\n`)
    .addRaw(total ? pie.join('\n') + '\n\n' : 'No CI failures in this window.\n\n')
    .addTable([
      [
        { data: 'Runs', header: true },
        { data: 'Jobs', header: true },
        { data: 'Passed on retry', header: true },
        { data: 'Failure', header: true },
        { data: 'Branches', header: true },
        { data: 'Example', header: true },
      ],
      ...sorted.map((entry) => [
        String(entry.count),
        String(entry.jobs),
        String(entry.flaked),
        entry.title,
        [...entry.branches].join(', '),
        `<a href="${entry.example}">job</a>`,
      ]),
    ])
    .write();

  return sorted.map((entry) => ({ ...entry, branches: [...entry.branches] }));
}
