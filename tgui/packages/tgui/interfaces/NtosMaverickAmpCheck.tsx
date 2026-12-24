import { Button, NoticeBox, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { PowerMonitorContent } from './PowerMonitor';

type Console = {
  ref: string;
  area: string;
  online: boolean;
};

type Data = {
  console_feed?: boolean;
  consoles?: Console[];
  watched?: string | null;
  history?: unknown;
};

// AmpCheck. A console shows its own cable, a PDA picks a power monitoring console on its Z level and shows that feed.
export const NtosMaverickAmpCheck = (props) => {
  const { act, data } = useBackend<Data>();
  const { console_feed, consoles = [], watched, history } = data;

  if (!console_feed) {
    return (
      <NtosWindow width={550} height={700}>
        <NtosWindow.Content>
          <PowerMonitorContent />
        </NtosWindow.Content>
      </NtosWindow>
    );
  }

  const sorted = [...consoles].sort((a, b) => a.area.localeCompare(b.area));
  const live = sorted.find((console) => console.ref === watched)?.online;

  return (
    <NtosWindow width={550} height={760}>
      <NtosWindow.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Section title="Power monitoring consoles on this level">
              {sorted.length === 0 ? (
                <NoticeBox>
                  No power monitoring consoles on this level.
                </NoticeBox>
              ) : (
                sorted.map((console) => (
                  <Button
                    key={console.ref}
                    icon="plug"
                    selected={console.ref === watched}
                    color={console.online ? undefined : 'bad'}
                    tooltip={
                      console.online
                        ? undefined
                        : 'No feed: the console is off or broken'
                    }
                    onClick={() =>
                      act('PRG_watch_console', { ref: console.ref })
                    }
                  >
                    {console.area}
                  </Button>
                ))
              )}
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            {live && history ? (
              <PowerMonitorContent />
            ) : (
              sorted.length > 0 && (
                <NoticeBox>
                  {watched
                    ? 'That console is not sending a feed.'
                    : 'Pick a console to see its feed.'}
                </NoticeBox>
              )
            )}
          </Stack.Item>
        </Stack>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
