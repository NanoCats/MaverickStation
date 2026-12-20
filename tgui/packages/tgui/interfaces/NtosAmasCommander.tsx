import {
  Box,
  Button,
  Dropdown,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';

type Directive = {
  path: string;
  name: string;
  desc: string;
};

type Unit = {
  ref: string;
  name: string;
  occupation: string;
  area: string;
  activity: string;
  status: string;
  objective: string;
  given_by: string | null;
  state: string | null;
  blocker: string | null;
  ended: string | null;
  progress: string | null;
  order_ref: string | null;
  directives: Directive[];
  down: boolean;
};

type Objective = {
  path: string;
  name: string;
  reserved: boolean;
};

type Machine = {
  ref: string;
  name: string;
};

type Reservation = {
  ref: string;
  what: string;
  given_by: string;
};

type Overview = {
  personnel: string;
  engine?: string;
  engine_good?: boolean;
  solars?: string;
  solars_good?: boolean;
  power?: string;
  power_good?: boolean;
};

type Data = {
  commander: string | null;
  departments: string[];
  department: string | null;
  units: Unit[];
  overview: Overview;
  objectives: Objective[];
  machines: Machine[];
  reservations: Reservation[];
};

/** The color a directive's state shows in */
const stateColor = (state: string | null) => {
  switch (state) {
    case 'Completed':
    case 'In progress':
      return 'good';
    case 'Acknowledged':
      return 'label';
    case 'Unsafe conditions':
    case 'No path':
    case 'Cancelled':
      return 'bad';
    default:
      return 'average';
  }
};

const UnitCard = (props: { unit: Unit }) => {
  const { act } = useBackend<Data>();
  const { unit } = props;
  return (
    <Section
      title={`${unit.name}, ${unit.occupation}`}
      buttons={
        unit.order_ref && (
          <Button
            icon="rotate-left"
            onClick={() => act('automatic', { unit: unit.ref })}
          >
            Return to Automatic Duties
          </Button>
        )
      }
    >
      <LabeledList>
        <LabeledList.Item label="Objective">
          <Box color={unit.order_ref ? 'good' : 'label'} inline>
            {unit.objective}
          </Box>
          {!!unit.given_by && (
            <Box color="label" inline ml={1}>
              (from {unit.given_by})
            </Box>
          )}
        </LabeledList.Item>
        {!!unit.state && (
          <LabeledList.Item label="State" color={stateColor(unit.state)}>
            {unit.ended || unit.state}
          </LabeledList.Item>
        )}
        {!!unit.blocker && (
          <LabeledList.Item
            label={unit.ended ? 'Outcome' : 'Held up by'}
            color={unit.ended ? undefined : 'average'}
          >
            {unit.blocker}
          </LabeledList.Item>
        )}
        <LabeledList.Item
          label="Doing now"
          color={unit.down ? 'bad' : undefined}
        >
          {unit.activity}
        </LabeledList.Item>
        {!!unit.progress && (
          <LabeledList.Item label="Last progress">
            {unit.progress}
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Location">{unit.area}</LabeledList.Item>
      </LabeledList>
      {unit.directives.length > 0 && (
        <Box mt={1}>
          {unit.directives.map((directive) => (
            <Button
              key={directive.path}
              tooltip={directive.desc}
              selected={unit.objective === directive.name}
              onClick={() =>
                act('direct', { unit: unit.ref, path: directive.path })
              }
            >
              {directive.name}
            </Button>
          ))}
        </Box>
      )}
    </Section>
  );
};

const OverviewSection = (props: { overview: Overview }) => {
  const { overview } = props;
  return (
    <Section title="Department">
      <LabeledList>
        <LabeledList.Item label="Personnel">
          {overview.personnel}
        </LabeledList.Item>
        {!!overview.engine && (
          <LabeledList.Item
            label="Engine"
            color={overview.engine_good ? 'good' : 'average'}
          >
            {overview.engine}
          </LabeledList.Item>
        )}
        {!!overview.solars && (
          <LabeledList.Item
            label="Solars"
            color={overview.solars_good ? 'good' : 'average'}
          >
            {overview.solars}
          </LabeledList.Item>
        )}
        {!!overview.power && (
          <LabeledList.Item
            label="Power"
            color={overview.power_good ? 'good' : 'average'}
          >
            {overview.power}
          </LabeledList.Item>
        )}
      </LabeledList>
    </Section>
  );
};

export const NtosAmasCommander = (props) => {
  const { act, data } = useBackend<Data>();
  const {
    commander,
    departments = [],
    department,
    units = [],
    overview = { personnel: '' },
    objectives = [],
    machines = [],
    reservations = [],
  } = data;

  if (!commander || !departments.length) {
    return (
      <NtosWindow width={600} height={680}>
        <NtosWindow.Content>
          <NoticeBox>
            {commander
              ? `${commander} is not a head of staff. Only heads of staff can direct AMAS units.`
              : "Insert a head of staff's ID to direct AMAS units."}
          </NoticeBox>
        </NtosWindow.Content>
      </NtosWindow>
    );
  }

  const freeObjectives = objectives.filter((objective) => !objective.reserved);

  return (
    <NtosWindow width={600} height={680}>
      <NtosWindow.Content scrollable>
        {departments.length > 1 && (
          <Tabs>
            {departments.map((name) => (
              <Tabs.Tab
                key={name}
                selected={name === department}
                onClick={() => act('select', { department: name })}
              >
                {name}
              </Tabs.Tab>
            ))}
          </Tabs>
        )}
        <OverviewSection overview={overview} />
        <Section title="Reserved for the crew">
          {reservations.length === 0 ? (
            <Box color="label">Nothing reserved. Units work on their own.</Box>
          ) : (
            reservations.map((reservation) => (
              <Stack key={reservation.ref} align="center" mb={0.5}>
                <Stack.Item grow>
                  {reservation.what}
                  <Box color="label" fontSize="0.9em">
                    By {reservation.given_by}
                  </Box>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="xmark"
                    onClick={() => act('release', { ref: reservation.ref })}
                  >
                    Release
                  </Button>
                </Stack.Item>
              </Stack>
            ))
          )}
          <Box mt={1}>
            {freeObjectives.map((objective) => (
              <Button
                key={objective.path}
                icon="hand"
                onClick={() =>
                  act('reserve_objective', { path: objective.path })
                }
              >
                Reserve {objective.name}
              </Button>
            ))}
          </Box>
          {machines.length > 0 && (
            <Dropdown
              mt={1}
              width="100%"
              selected=""
              placeholder="Reserve a machine a unit is working on"
              options={machines.map((machine) => machine.name)}
              onSelected={(value) => {
                const machine = machines.find((entry) => entry.name === value);
                if (machine) {
                  act('reserve_machine', { ref: machine.ref });
                }
              }}
            />
          )}
        </Section>
        {units.length === 0 ? (
          <NoticeBox>No AMAS units on duty in {department}.</NoticeBox>
        ) : (
          units.map((unit) => <UnitCard key={unit.ref} unit={unit} />)
        )}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
