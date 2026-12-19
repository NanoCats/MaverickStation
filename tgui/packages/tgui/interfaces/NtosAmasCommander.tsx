import {
  Box,
  Button,
  NoticeBox,
  Section,
  Stack,
  Table,
  Tabs,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';

type Unit = {
  name: string;
  kind: string;
  doing: string;
  area: string;
  down: boolean;
};

type Job = {
  path: string;
  name: string;
  order: string | null;
  given_by: string | null;
};

type Data = {
  commander: string | null;
  departments: string[];
  department: string | null;
  units: Unit[];
  jobs: Job[];
  stood_down: boolean;
  stood_down_left: string | null;
};

export const NtosAmasCommander = (props) => {
  const { act, data } = useBackend<Data>();
  const {
    commander,
    departments = [],
    department,
    units = [],
    jobs = [],
    stood_down,
    stood_down_left,
  } = data;

  if (!commander) {
    return (
      <NtosWindow width={520} height={560}>
        <NtosWindow.Content>
          <NoticeBox>
            Insert a head of staff's ID to give AMAS orders.
          </NoticeBox>
        </NtosWindow.Content>
      </NtosWindow>
    );
  }

  if (!departments.length) {
    return (
      <NtosWindow width={520} height={560}>
        <NtosWindow.Content>
          <NoticeBox>
            {commander} is not a head of staff. Only heads of staff can give
            AMAS units orders.
          </NoticeBox>
        </NtosWindow.Content>
      </NtosWindow>
    );
  }

  return (
    <NtosWindow width={520} height={560}>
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
        <Section
          title={`${department} units`}
          buttons={
            stood_down ? (
              <Button icon="bullhorn" onClick={() => act('call_back')}>
                Call back in
              </Button>
            ) : (
              <Button.Confirm
                icon="hand"
                color="bad"
                confirmContent="Send them all away?"
                onClick={() => act('stand_down')}
              >
                Stand down
              </Button.Confirm>
            )
          }
        >
          {stood_down && (
            <NoticeBox>
              Stood down. No units come in for {stood_down_left}, unless you
              call them back.
            </NoticeBox>
          )}
          {units.length === 0 ? (
            <Box color="label">No AMAS units on duty here.</Box>
          ) : (
            <Table>
              {units.map((unit) => (
                <Table.Row key={unit.name} className="candystripe">
                  <Table.Cell bold color={unit.down ? 'bad' : undefined}>
                    {unit.name}
                    <Box color="label" fontSize="0.9em">
                      {unit.kind}, {unit.area}
                    </Box>
                  </Table.Cell>
                  <Table.Cell>{unit.doing}</Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </Section>
        <Section title="Orders">
          {jobs.length === 0 ? (
            <Box color="label">There are no units here to give orders to.</Box>
          ) : (
            <Stack vertical>
              {jobs.map((job) => (
                <Stack.Item key={job.path}>
                  <Stack align="center">
                    <Stack.Item grow>
                      {job.name}
                      {job.order && (
                        <Box
                          color={job.order === 'first' ? 'good' : 'average'}
                          fontSize="0.9em"
                        >
                          {job.order === 'first'
                            ? 'Done first'
                            : 'Hands off, crew has it'}
                          {job.given_by ? ` (${job.given_by})` : ''}
                        </Box>
                      )}
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        icon="angles-up"
                        selected={job.order === 'first'}
                        onClick={() => act('first', { path: job.path })}
                      >
                        Do first
                      </Button>
                      <Button
                        icon="hand"
                        selected={job.order === 'hands off'}
                        onClick={() => act('hands_off', { path: job.path })}
                      >
                        I've got it
                      </Button>
                      <Button
                        icon="xmark"
                        disabled={!job.order}
                        onClick={() => act('lift', { path: job.path })}
                      >
                        Lift
                      </Button>
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
              ))}
            </Stack>
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
