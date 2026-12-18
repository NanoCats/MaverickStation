import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  NumberInput,
  ProgressBar,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type PrefCount = {
  answer: string;
  count: number;
};

type ChaosPart = {
  name: string;
  points: number;
};

type Reading = {
  headcount: number;
  players: number;
  amas: number;
  automatons: number;
  cyborgs: number;
  event_population: number;
  event_automatons: number;
  event_cyborgs: number;
  prefs: PrefCount[];
  appetite: number;
  fighter_present: boolean;
  armed: number;
  armored: number;
  security: number;
  medical: number;
  readiness_score: number;
  readiness: number;
  chaos_parts: ChaosPart[];
  chaos: number;
  taken_ago: number;
};

type Timed = {
  name: string;
  size?: number;
  in: number;
};

type Data = {
  running: boolean;
  storyteller: string;
  standby: boolean;
  halted: boolean;
  round_started: boolean;
  intensity?: number;
  admin_intensity?: number;
  target?: number;
  gap?: number;
  reading?: Reading;
  plan_note?: string;
  planned?: string;
  planned_size?: number;
  planned_for?: number;
  next_assessment?: number;
  pressure_ready?: number;
  ambient_ready?: number;
  residual?: number;
  bought?: number;
  scheduled?: Timed[];
  declined?: Timed[];
  decisions?: string[];
};

const seconds = (value?: number) => {
  if (!value) {
    return 'now';
  }
  const minutes = Math.floor(value / 60);
  const rest = value % 60;
  return minutes ? `${minutes}m ${rest}s` : `${rest}s`;
};

const Status = (props: { data: Data }) => {
  const { data } = props;
  if (data.standby) {
    return (
      <NoticeBox info>
        On standby from Debug Cheats. Nothing rolls until the box is unticked.
      </NoticeBox>
    );
  }
  if (data.halted) {
    return <NoticeBox info>The storyteller is halted by an admin.</NoticeBox>;
  }
  if (!data.running) {
    return (
      <NoticeBox danger>
        Smart Reactive is not running. The storyteller this round is{' '}
        {data.storyteller}. Readings here are for a look only.
      </NoticeBox>
    );
  }
  return <NoticeBox success>Smart Reactive is running.</NoticeBox>;
};

const Overview = (props: { data: Data }) => {
  const { act } = useBackend<Data>();
  const { data } = props;
  const target = data.target || 0;
  const chaos = data.reading?.chaos || 0;
  const scale = Math.max(target, chaos, 1) * 1.25;
  return (
    <Section
      title="Target and chaos"
      buttons={
        <Button icon="eye" onClick={() => act('assess')}>
          Assess now
        </Button>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Target">
          <ProgressBar value={target} maxValue={scale} color="blue">
            {target}
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Measured chaos">
          <ProgressBar
            value={chaos}
            maxValue={scale}
            color={chaos > target ? 'red' : 'orange'}
          >
            {chaos}
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Gap">
          {data.gap} {(data.gap || 0) < 2 ? '(nothing to add)' : ''}
        </LabeledList.Item>
        <LabeledList.Item label="Intensity">
          {data.intensity} (admin multiplier{' '}
          <NumberInput
            value={data.admin_intensity || 1}
            minValue={0}
            maxValue={3}
            step={0.05}
            width="60px"
            onChange={(value) => act('set_intensity', { value })}
          />
          )
        </LabeledList.Item>
        <LabeledList.Item label="Next look">
          {seconds(data.next_assessment)}
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const Plan = (props: { data: Data }) => {
  const { data } = props;
  return (
    <Section title="Next planned event">
      <LabeledList>
        <LabeledList.Item label="Plan">
          {data.planned
            ? `${data.planned} (size ${data.planned_size}, wanted about ${data.planned_for})`
            : 'None'}
        </LabeledList.Item>
        <LabeledList.Item label="Why">{data.plan_note}</LabeledList.Item>
        <LabeledList.Item label="Next threat allowed">
          {seconds(data.pressure_ready)}
        </LabeledList.Item>
        <LabeledList.Item label="Next background event">
          {seconds(data.ambient_ready)}
        </LabeledList.Item>
        <LabeledList.Item label="Bought this round">
          {data.bought}
        </LabeledList.Item>
      </LabeledList>
      {!!data.scheduled?.length && (
        <Box mt={1}>
          <Box bold>Scheduled</Box>
          {data.scheduled.map((event, index) => (
            <Box key={index}>
              {event.name} (size {event.size}) in {seconds(event.in)}
            </Box>
          ))}
        </Box>
      )}
      {!!data.declined?.length && (
        <Box mt={1}>
          <Box bold>Nobody took these, left out for</Box>
          {data.declined.map((event, index) => (
            <Box key={index}>
              {event.name}: {seconds(event.in)}
            </Box>
          ))}
        </Box>
      )}
    </Section>
  );
};

const Crew = (props: { reading: Reading }) => {
  const { reading } = props;
  return (
    <Section title={`Crew (read ${reading.taken_ago}s ago)`}>
      <LabeledList>
        <LabeledList.Item label="Headcount">
          {reading.headcount} ({reading.players} players,{' '}
          {reading.automatons} automatons, {reading.cyborgs} cyborgs)
        </LabeledList.Item>
        <LabeledList.Item label="Event population">
          {reading.event_population} (
          {reading.event_population -
            reading.event_automatons -
            reading.event_cyborgs}{' '}
          players, {reading.event_automatons} automatons,{' '}
          {reading.event_cyborgs} cyborgs)
        </LabeledList.Item>
        <LabeledList.Item label="Appetite">
          {reading.appetite}
          {reading.fighter_present ? ', someone wants fights' : ''}
        </LabeledList.Item>
        {reading.prefs.map((pref) => (
          <LabeledList.Item key={pref.answer} label={pref.answer}>
            {pref.count}
          </LabeledList.Item>
        ))}
        <LabeledList.Item label="Readiness">
          {reading.readiness} (score {reading.readiness_score})
        </LabeledList.Item>
        <LabeledList.Item label="Armed / armored">
          {reading.armed} / {reading.armored}
        </LabeledList.Item>
        <LabeledList.Item label="Security / medical">
          {reading.security} / {reading.medical}
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const Chaos = (props: { reading: Reading }) => {
  const { reading } = props;
  return (
    <Section title="What counts as chaos">
      <Table>
        {reading.chaos_parts.map((part) => (
          <Table.Row key={part.name}>
            <Table.Cell>{part.name}</Table.Cell>
            <Table.Cell collapsing textAlign="right">
              {part.points}
            </Table.Cell>
          </Table.Row>
        ))}
      </Table>
    </Section>
  );
};

export const SmartReactivePanel = () => {
  const { data } = useBackend<Data>();
  return (
    <Window width={720} height={680} title="Smart Reactive">
      <Window.Content scrollable>
        <Status data={data} />
        <Overview data={data} />
        <Plan data={data} />
        {data.reading ? (
          <Stack>
            <Stack.Item grow>
              <Crew reading={data.reading} />
            </Stack.Item>
            <Stack.Item grow>
              <Chaos reading={data.reading} />
            </Stack.Item>
          </Stack>
        ) : (
          <NoticeBox>No reading yet. Assess now takes one.</NoticeBox>
        )}
        <Section title="Decisions, newest first">
          {data.decisions?.length ? (
            data.decisions.map((line, index) => <Box key={index}>{line}</Box>)
          ) : (
            <Box color="label">Nothing yet.</Box>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
