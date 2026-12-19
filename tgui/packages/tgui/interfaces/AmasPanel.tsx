import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  LabeledList,
  NoticeBox,
  NumberInput,
  ProgressBar,
  Section,
  Stack,
  Table,
  Tabs,
  TextArea,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Unit = {
  ref: string;
  name: string;
  kind: string;
  job: string;
  department: string;
  area: string;
  coords: string;
  health: number;
  dead: boolean;
  doing: string;
  reason: string;
  paused: boolean;
  self_paused: boolean;
  leaving: boolean;
  ordered: boolean;
  charge: number | null;
  status: string;
  status_reason: string | null;
  status_color: string;
};

type ReportLine = [string, string];

type TaskEntry = {
  type: string;
  name: string;
  current: boolean;
};

type Details = Unit & {
  brain: string;
  tasks: TaskEntry[];
  current_task: string | null;
  path_target: string | null;
  path_length: number;
  unreachable: number;
  skipped: number;
  home: string;
  assignment: string | null;
  skill: string;
  log: string[];
  status_report: ReportLine[];
  debug: ReportLine[];
};

type Watchdog = {
  type: string;
  name: string;
  department: string;
  health: number;
  state: string;
  status: string;
  can_build: boolean;
  can_send: boolean;
  staffed: boolean;
};

type Job = {
  type: string;
  title: string;
  department: string;
  brain: string;
  has_work: boolean;
  staff: number;
  headcount: number;
};

type UnitModel = {
  type: string;
  name: string;
  work: string;
  staff: number;
  headcount: number;
};

type Department = {
  name: string;
  paused: boolean;
};

type Tool = {
  verb: string;
  name: string;
  desc: string;
  state: string | null;
  disabled: boolean;
};

type ToolGroup = {
  name: string;
  tools: Tool[];
};

type Data = {
  paused: boolean;
  round_time: string;
  ladder: string;
  pathing: string;
  units: Unit[];
  watchdogs: Watchdog[];
  jobs: Job[];
  unit_models: UnitModel[];
  departments: Department[];
  tools: ToolGroup[];
  selected: Details | null;
  status_words: boolean;
};

const ALL_DEPARTMENTS = 'All departments';

export const AmasPanel = (props) => {
  const { act, data } = useBackend<Data>();
  const [tab, setTab] = useState('roster');

  return (
    <Window title="AMAS Control Panel" width={900} height={720} theme="admin">
      <Window.Content scrollable>
        <Stack vertical fill>
          <Stack.Item>
            <Section
              title={`AMAS, round time ${data.round_time}`}
              buttons={
                <>
                  <Button icon="route" tooltip={data.pathing}>
                    Pathing
                  </Button>
                  <Button
                    icon="comment-dots"
                    selected={data.status_words}
                    tooltip="Show the status words under every unit's light on the diagnostic HUD, not only blocked or endangered ones"
                    onClick={() => act('status_words')}
                  >
                    Status words
                  </Button>
                  <Button
                    icon="file-export"
                    tooltip="Save a behaviour report for every unit"
                    onClick={() => act('export_report', { all: true })}
                  >
                    Export all
                  </Button>
                  <Button
                    icon="layer-group"
                    tooltip={data.ladder}
                    onClick={() => act('ladder')}
                  >
                    Escalation ladder
                  </Button>
                  <Button
                    icon={data.paused ? 'play' : 'pause'}
                    color={data.paused ? 'bad' : 'default'}
                    onClick={() => act('pause_all')}
                  >
                    {data.paused ? 'Unpause all of AMAS' : 'Pause all of AMAS'}
                  </Button>
                </>
              }
            >
              {data.paused && (
                <NoticeBox danger>
                  AMAS is paused. No body works and nobody new is sent.
                </NoticeBox>
              )}
              <Tabs>
                <Tabs.Tab
                  selected={tab === 'roster'}
                  onClick={() => setTab('roster')}
                >
                  Roster ({data.units.length})
                </Tabs.Tab>
                <Tabs.Tab
                  selected={tab === 'staffing'}
                  onClick={() => setTab('staffing')}
                >
                  Staffing
                </Tabs.Tab>
                <Tabs.Tab
                  selected={tab === 'functions'}
                  onClick={() => setTab('functions')}
                >
                  Station functions
                </Tabs.Tab>
                <Tabs.Tab
                  selected={tab === 'tools'}
                  onClick={() => setTab('tools')}
                >
                  Tools
                </Tabs.Tab>
              </Tabs>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            {tab === 'roster' && <Roster />}
            {tab === 'staffing' && <Staffing />}
            {tab === 'functions' && <Functions />}
            {tab === 'tools' && <Tools />}
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const Roster = (props) => {
  const { act, data } = useBackend<Data>();
  const [department, setDepartment] = useState(ALL_DEPARTMENTS);
  const units = data.units.filter(
    (unit) => department === ALL_DEPARTMENTS || unit.department === department,
  );
  const selectedRef = data.selected?.ref;

  return (
    <>
      <Section
        title="Bodies"
        buttons={
          <Dropdown
            width="180px"
            selected={department}
            options={[
              ALL_DEPARTMENTS,
              ...data.departments.map((entry) => entry.name),
            ]}
            onSelected={setDepartment}
          />
        }
      >
        {units.length === 0 ? (
          <Box color="label">No AMAS bodies here.</Box>
        ) : (
          <Table>
            <Table.Row header>
              <Table.Cell>Name</Table.Cell>
              <Table.Cell>Job</Table.Cell>
              <Table.Cell>Location</Table.Cell>
              <Table.Cell>Health</Table.Cell>
              <Table.Cell>Status</Table.Cell>
              <Table.Cell>Doing</Table.Cell>
            </Table.Row>
            {units.map((unit) => (
              <Table.Row
                key={unit.ref}
                className="candystripe"
                onClick={() => act('select', { ref: unit.ref })}
                style={{ cursor: 'pointer' }}
              >
                <Table.Cell bold={unit.ref === selectedRef}>
                  {unit.ref === selectedRef ? '> ' : ''}
                  {unit.name}
                </Table.Cell>
                <Table.Cell>
                  {unit.job} ({unit.kind})
                </Table.Cell>
                <Table.Cell>{unit.area}</Table.Cell>
                <Table.Cell>
                  {unit.dead ? (
                    <Box color="bad">Destroyed</Box>
                  ) : (
                    <ProgressBar
                      value={unit.health / 100}
                      ranges={{
                        good: [0.6, Infinity],
                        average: [0.3, 0.6],
                        bad: [-Infinity, 0.3],
                      }}
                    >
                      {unit.health}%
                      {unit.charge !== null ? `, cell ${unit.charge}%` : ''}
                    </ProgressBar>
                  )}
                </Table.Cell>
                <Table.Cell>
                  <Box inline color={unit.status_color}>
                    {'\u25A0 '}
                  </Box>
                  {unit.status}
                  {unit.status_reason ? `: ${unit.status_reason}` : ''}
                </Table.Cell>
                <Table.Cell color={unit.paused ? 'average' : undefined}>
                  {unit.doing}
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        )}
      </Section>
      {data.selected ? (
        <UnitDetails unit={data.selected} />
      ) : (
        <Section>
          <Box color="label">
            Click a body to see what it is doing and give it orders.
          </Box>
        </Section>
      )}
    </>
  );
};

const UnitDetails = (props: { unit: Details }) => {
  const { act } = useBackend<Data>();
  const { unit } = props;
  const ref = unit.ref;

  return (
    <Section
      title={unit.name}
      buttons={
        <>
          <Button icon="ghost" onClick={() => act('follow', { ref })}>
            Follow
          </Button>
          <Button icon="location-arrow" onClick={() => act('jump', { ref })}>
            Jump
          </Button>
          <Button
            icon="file-export"
            onClick={() => act('export_report', { ref })}
          >
            Export Behaviour Report
          </Button>
        </>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Doing">{unit.doing}</LabeledList.Item>
        <LabeledList.Item label="Why">{unit.reason}</LabeledList.Item>
        <LabeledList.Item label="Job">
          {unit.job}, {unit.department} ({unit.brain})
        </LabeledList.Item>
        <LabeledList.Item label="Location">
          {unit.area} ({unit.coords})
        </LabeledList.Item>
        <LabeledList.Item label="Assignment">
          {unit.assignment || 'None, hired by hand'}
        </LabeledList.Item>
        <LabeledList.Item label="Home">{unit.home}</LabeledList.Item>
      </LabeledList>
      <Section title="Status">
        <LabeledList>
          {unit.status_report.map(([label, text]) => (
            <LabeledList.Item
              key={label}
              label={label}
              color={label === 'Status' ? unit.status_color : undefined}
            >
              {text}
            </LabeledList.Item>
          ))}
        </LabeledList>
      </Section>
      <Section title="Orders">
        <Stack wrap>
          <Stack.Item>
            <Button
              icon="person-walking"
              onClick={() => act('send_here', { ref })}
            >
              Walk to me
            </Button>
          </Stack.Item>
          <Stack.Item>
            <Button
              icon="ban"
              disabled={!unit.current_task}
              onClick={() => act('cancel_task', { ref })}
            >
              Cancel task
            </Button>
          </Stack.Item>
          <Stack.Item>
            <Button
              icon={unit.self_paused ? 'play' : 'pause'}
              color={unit.self_paused ? 'average' : 'default'}
              onClick={() => act('pause', { ref })}
            >
              {unit.self_paused ? 'Unpause' : 'Pause'}
            </Button>
          </Stack.Item>
          <Stack.Item>
            <Button.Confirm
              icon="door-open"
              disabled={unit.leaving}
              onClick={() => act('recall', { ref })}
            >
              {unit.leaving ? 'Leaving' : 'Send home'}
            </Button.Confirm>
          </Stack.Item>
          <Stack.Item>
            <Button icon="rotate" onClick={() => act('reset', { ref })}>
              Reset
            </Button>
          </Stack.Item>
          <Stack.Item>
            <Button
              icon="house"
              onClick={() => act('reset', { ref, home: true })}
            >
              Reset and move home
            </Button>
          </Stack.Item>
          <Stack.Item>
            <Button icon="bolt" onClick={() => act('teleport_here', { ref })}>
              Teleport to me
            </Button>
          </Stack.Item>
        </Stack>
      </Section>
      <Section title="Task list (in priority order)">
        <Table>
          {unit.tasks.map((task) => (
            <Table.Row key={task.type} className="candystripe">
              <Table.Cell bold={task.current}>
                {task.current ? '> ' : ''}
                {task.name}
              </Table.Cell>
              <Table.Cell collapsing>
                <Button
                  onClick={() => act('assign_task', { ref, task: task.type })}
                >
                  Do this now
                </Button>
              </Table.Cell>
            </Table.Row>
          ))}
        </Table>
      </Section>
      <Section title="Debug">
        <LabeledList>
          <LabeledList.Item label="Current task">
            {unit.current_task || 'None'}
            {unit.ordered ? ' (admin order)' : ''}
          </LabeledList.Item>
          <LabeledList.Item label="Walking to">
            {unit.path_target
              ? `${unit.path_target}, ${unit.path_length} steps left`
              : 'Nowhere'}
          </LabeledList.Item>
          <LabeledList.Item label="Given up on">
            {unit.unreachable} targets
          </LabeledList.Item>
          <LabeledList.Item label="Leaving alone">
            {unit.skipped} targets
          </LabeledList.Item>
          <LabeledList.Item label="Combat skill">{unit.skill}</LabeledList.Item>
          {unit.debug.map(([label, text]) => (
            <LabeledList.Item key={label} label={label}>
              {text}
            </LabeledList.Item>
          ))}
        </LabeledList>
        <Box mt={1} mb={0.5} color="label">
          Activity log (select all and copy)
        </Box>
        <TextArea
          height="160px"
          fluid
          value={unit.log.join('\n')}
          onChange={() => undefined}
        />
      </Section>
    </Section>
  );
};

const Staffing = (props) => {
  const { act, data } = useBackend<Data>();
  const [department, setDepartment] = useState(ALL_DEPARTMENTS);
  const jobs = data.jobs.filter(
    (job) => department === ALL_DEPARTMENTS || job.department === department,
  );

  return (
    <>
      <Section title="Department switches">
        <Stack wrap>
          {data.departments.map((entry) => (
            <Stack.Item key={entry.name}>
              <Button
                icon={entry.paused ? 'play' : 'pause'}
                color={entry.paused ? 'bad' : 'default'}
                onClick={() =>
                  act('pause_department', { department: entry.name })
                }
              >
                {entry.paused ? `Unpause ${entry.name}` : `Pause ${entry.name}`}
              </Button>
            </Stack.Item>
          ))}
        </Stack>
      </Section>
      <Section
        title="Jobs"
        buttons={
          <Dropdown
            width="180px"
            selected={department}
            options={[
              ALL_DEPARTMENTS,
              ...data.departments.map((entry) => entry.name),
            ]}
            onSelected={setDepartment}
          />
        }
      >
        <Box color="label" mb={1}>
          A headcount keeps that many automatons in the job no matter what the
          station needs. Set it to 0 to go back to staffing by need. Jobs with
          no AMAS work only walk their department.
        </Box>
        <Table>
          <Table.Row header>
            <Table.Cell>Job</Table.Cell>
            <Table.Cell>Work</Table.Cell>
            <Table.Cell>On duty</Table.Cell>
            <Table.Cell>Headcount</Table.Cell>
            <Table.Cell>Hire</Table.Cell>
          </Table.Row>
          {jobs.map((job) => (
            <Table.Row key={job.type} className="candystripe">
              <Table.Cell>{job.title}</Table.Cell>
              <Table.Cell color={job.has_work ? 'good' : 'label'}>
                {job.has_work ? job.brain : 'Walks around'}
              </Table.Cell>
              <Table.Cell>{job.staff}</Table.Cell>
              <Table.Cell>
                <NumberInput
                  step={1}
                  width="45px"
                  minValue={0}
                  maxValue={10}
                  value={job.headcount}
                  onChange={(value) =>
                    act('set_headcount', { job: job.type, count: value })
                  }
                />
              </Table.Cell>
              <Table.Cell collapsing>
                <Button onClick={() => act('hire', { job: job.type })}>
                  At arrivals
                </Button>
                <Button
                  onClick={() => act('hire', { job: job.type, here: true })}
                >
                  Here
                </Button>
              </Table.Cell>
            </Table.Row>
          ))}
        </Table>
      </Section>
      <Section title="Cyborgs">
        <Box color="label" mb={1}>
          A headcount keeps that many cyborgs of the model, built at the AMAS
          factory one at a time. Models with station work do it; the rest
          patrol. Set it to 0 to go back to building by need.
        </Box>
        <Table>
          <Table.Row header>
            <Table.Cell>Model</Table.Cell>
            <Table.Cell>Work</Table.Cell>
            <Table.Cell>On duty</Table.Cell>
            <Table.Cell>Headcount</Table.Cell>
          </Table.Row>
          {data.unit_models.map((model) => (
            <Table.Row key={model.type} className="candystripe">
              <Table.Cell>{model.name}</Table.Cell>
              <Table.Cell>{model.work}</Table.Cell>
              <Table.Cell>{model.staff}</Table.Cell>
              <Table.Cell>
                <NumberInput
                  step={1}
                  width="45px"
                  minValue={0}
                  maxValue={20}
                  value={model.headcount}
                  onChange={(value) =>
                    act('set_unit_headcount', {
                      model: model.type,
                      count: value,
                    })
                  }
                />
              </Table.Cell>
            </Table.Row>
          ))}
        </Table>
      </Section>
    </>
  );
};

const Functions = (props) => {
  const { act, data } = useBackend<Data>();

  return (
    <Section title="Station functions AMAS watches">
      <Table>
        <Table.Row header>
          <Table.Cell>Function</Table.Cell>
          <Table.Cell>Health</Table.Cell>
          <Table.Cell>State</Table.Cell>
          <Table.Cell>Reading</Table.Cell>
          <Table.Cell>Send help now</Table.Cell>
        </Table.Row>
        {data.watchdogs.map((watchdog) => (
          <Table.Row key={watchdog.type} className="candystripe">
            <Table.Cell>
              {watchdog.name} ({watchdog.department})
            </Table.Cell>
            <Table.Cell>
              <ProgressBar
                value={watchdog.health / 100}
                ranges={{
                  good: [0.99, Infinity],
                  average: [0.5, 0.99],
                  bad: [-Infinity, 0.5],
                }}
              >
                {watchdog.health}%
              </ProgressBar>
            </Table.Cell>
            <Table.Cell>
              {watchdog.state}
              {watchdog.staffed ? ', body on duty' : ''}
            </Table.Cell>
            <Table.Cell>{watchdog.status}</Table.Cell>
            <Table.Cell collapsing>
              {watchdog.can_build && (
                <Button
                  onClick={() => act('build_unit', { watchdog: watchdog.type })}
                >
                  Build cyborg
                </Button>
              )}
              {watchdog.can_send && (
                <Button
                  onClick={() =>
                    act('send_automaton', { watchdog: watchdog.type })
                  }
                >
                  Send automaton
                </Button>
              )}
              {!watchdog.can_build && !watchdog.can_send && (
                <Box color="label">No body for this yet</Box>
              )}
            </Table.Cell>
          </Table.Row>
        ))}
      </Table>
    </Section>
  );
};

const Tools = (props) => {
  const { act, data } = useBackend<Data>();

  return (
    <>
      {data.tools.map((group) => (
        <Section key={group.name} title={group.name}>
          <Table>
            {group.tools.map((tool) => (
              <Table.Row key={tool.verb} className="candystripe">
                <Table.Cell collapsing>
                  <Button
                    fluid
                    disabled={tool.disabled}
                    tooltip={tool.desc}
                    onClick={() => act('verb', { verb: tool.verb })}
                  >
                    {tool.name}
                  </Button>
                </Table.Cell>
                <Table.Cell>
                  <Box color="label">{tool.state}</Box>
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        </Section>
      ))}
    </>
  );
};
