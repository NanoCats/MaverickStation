import { Dropdown, NoticeBox, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { PowerMonitorContent } from './PowerMonitor';

type Console = {
  name: string;
  online: BooleanLike;
  ref: string;
};

type Data = {
  attached: BooleanLike;
  consoles?: Console[];
  remote?: BooleanLike;
  selected?: string | null;
};

// AmpCheck. On a console it reads the local powernet. On a PDA or laptop it
// reads a power monitoring console on the same Z level.
export const MaverickNtosAmpCheck = (props) => {
  const { data } = useBackend<Data>();

  return (
    <NtosWindow width={550} height={700}>
      <NtosWindow.Content>
        {data.remote ? <RemoteContent /> : <PowerMonitorContent />}
      </NtosWindow.Content>
    </NtosWindow>
  );
};

const RemoteContent = (props) => {
  const { act, data } = useBackend<Data>();
  const { attached, consoles = [], selected } = data;
  const selectedConsole = consoles.find((console) => console.ref === selected);

  let notice: string | null = null;
  if (consoles.length === 0) {
    notice = 'No power monitoring consoles on this level.';
  } else if (!selectedConsole) {
    notice = 'Pick a console to view its feed.';
  } else if (!attached) {
    notice = 'That console is not connected to a powernet.';
  }

  return (
    <Stack fill vertical>
      <Stack.Item>
        <Section title="Console">
          <Dropdown
            width="100%"
            disabled={consoles.length === 0}
            placeholder="Select a console..."
            selected={selected ?? undefined}
            displayText={selectedConsole?.name}
            options={consoles.map((console) => ({
              displayText: console.online
                ? console.name
                : `${console.name} (offline)`,
              value: console.ref,
            }))}
            onSelected={(value) => act('select_console', { ref: value })}
          />
        </Section>
      </Stack.Item>
      <Stack.Item grow>
        {notice ? <NoticeBox>{notice}</NoticeBox> : <PowerMonitorContent />}
      </Stack.Item>
    </Stack>
  );
};
