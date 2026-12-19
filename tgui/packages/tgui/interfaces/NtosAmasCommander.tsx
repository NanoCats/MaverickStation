import { useState } from 'react';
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

type Job = {
  path: string;
  name: string;
};

type Unit = {
  ref: string;
  name: string;
  kind: string;
  assignment: string;
  area: string;
  doing: string;
  status: string;
  blocker: string | null;
  order: string | null;
  order_ref: string | null;
  jobs: Job[];
  down: boolean;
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

type Data = {
  commander: string | null;
  departments: string[];
  department: string | null;
  units: Unit[];
  jobs: Job[];
  machines: Machine[];
  reservations: Reservation[];
};

const UnitCard = (props: { unit: Unit }) => {
  const { act } = useBackend<Data>();
  const { unit } = props;
  const [picked, setPicked] = useState<string>('');
  const pickedJob = unit.jobs.find((job) => job.name === picked);
  return (
    <Section
      title={`${unit.name} (${unit.kind})`}
      buttons={
        unit.order_ref && (
          <Button
            icon="xmark"
            onClick={() => act('release', { ref: unit.order_ref })}
          >
            Release
          </Button>
        )
      }
    >
      <LabeledList>
        <LabeledList.Item label="Assignment">
          {unit.assignment}
        </LabeledList.Item>
        <LabeledList.Item label="Location">{unit.area}</LabeledList.Item>
        <LabeledList.Item label="Doing" color={unit.down ? 'bad' : undefined}>
          {unit.doing}
        </LabeledList.Item>
        {!!unit.blocker && (
          <LabeledList.Item label="Held up" color="average">
            {unit.blocker}
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Order" color={unit.order ? 'good' : 'label'}>
          {unit.order || 'None, working on its own'}
        </LabeledList.Item>
      </LabeledList>
      {unit.jobs.length > 0 && (
        <Stack mt={1}>
          <Stack.Item grow>
            <Dropdown
              width="100%"
              selected={picked}
              placeholder="Pick a job to do first"
              options={unit.jobs.map((job) => job.name)}
              onSelected={(value) => setPicked(value)}
            />
          </Stack.Item>
          <Stack.Item>
            <Button
              icon="angles-up"
              disabled={!pickedJob}
              onClick={() =>
                pickedJob &&
                act('prioritise', { unit: unit.ref, path: pickedJob.path })
              }
            >
              Prioritise
            </Button>
          </Stack.Item>
        </Stack>
      )}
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
    jobs = [],
    machines = [],
    reservations = [],
  } = data;

  if (!commander || !departments.length) {
    return (
      <NtosWindow width={560} height={640}>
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

  return (
    <NtosWindow width={560} height={640}>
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
          <Stack mt={1}>
            <Stack.Item grow>
              <Dropdown
                width="100%"
                selected=""
                placeholder="Reserve a kind of job"
                options={jobs.map((job) => job.name)}
                onSelected={(value) => {
                  const job = jobs.find((entry) => entry.name === value);
                  if (job) {
                    act('reserve_job', { path: job.path });
                  }
                }}
              />
            </Stack.Item>
            <Stack.Item grow>
              <Dropdown
                width="100%"
                selected=""
                placeholder="Reserve a machine"
                options={machines.map((machine) => machine.name)}
                onSelected={(value) => {
                  const machine = machines.find(
                    (entry) => entry.name === value,
                  );
                  if (machine) {
                    act('reserve_machine', { ref: machine.ref });
                  }
                }}
              />
            </Stack.Item>
          </Stack>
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
