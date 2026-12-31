// MAVERICK FILE - Request Central Command Support: department, then team, then a reason. AMAS answers it.
import { useState } from 'react';
import { Box, Button, Flex, Modal } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { MessageModal } from './MessageModal';
import type { CommsConsoleData } from './types';

type SupportTeam = {
  id: string;
  department: string;
  name: string;
  desc: string;
};

type SupportData = CommsConsoleData & {
  maverickSupport?: {
    teams: SupportTeam[];
    waits: Record<string, number>;
  };
};

const DEPARTMENTS = [
  { id: 'security', name: 'Security', icon: 'shield-alt' },
  { id: 'medical', name: 'Medical', icon: 'briefcase-medical' },
  { id: 'engineering', name: 'Engineering', icon: 'wrench' },
];

function formatWait(seconds: number) {
  const minutes = Math.floor(seconds / 60);
  const rest = seconds % 60;
  return minutes > 0 ? `${minutes}m ${rest}s` : `${rest}s`;
}

export function MaverickSupportButton() {
  const { act, data } = useBackend<SupportData>();
  const support = data.maverickSupport;
  const [department, setDepartment] = useState('');
  const [team, setTeam] = useState<SupportTeam | null>(null);
  const [open, setOpen] = useState(false);

  if (!support) {
    return null;
  }

  const close = () => {
    setOpen(false);
    setDepartment('');
    setTeam(null);
  };

  return (
    <>
      <Button icon="hands-helping" onClick={() => setOpen(true)}>
        Request Central Command Support
      </Button>

      {open && !team && (
        <Modal>
          <Flex direction="column" width="320px">
            <Flex.Item fontSize="16px" mb={1}>
              {department ? 'Choose a team' : 'Choose a department'}
            </Flex.Item>

            {!department &&
              DEPARTMENTS.map((dept) => {
                const wait = support.waits[dept.id] || 0;
                return (
                  <Flex.Item key={dept.id} mb={0.5}>
                    <Button
                      fluid
                      icon={dept.icon}
                      disabled={wait > 0}
                      tooltip={
                        wait > 0
                          ? `No team free for ${formatWait(wait)}`
                          : undefined
                      }
                      onClick={() => setDepartment(dept.id)}
                    >
                      {dept.name}
                    </Button>
                  </Flex.Item>
                );
              })}

            {!!department &&
              support.teams
                .filter((choice) => choice.department === department)
                .map((choice) => (
                  <Flex.Item key={choice.id} mb={0.5}>
                    <Button fluid onClick={() => setTeam(choice)}>
                      {choice.name}
                    </Button>
                    <Box color="label" ml={1}>
                      {choice.desc}
                    </Box>
                  </Flex.Item>
                ))}

            <Flex.Item mt={1}>
              {!!department && (
                <Button icon="arrow-left" onClick={() => setDepartment('')}>
                  Back
                </Button>
              )}
              <Button icon="times" color="bad" onClick={close}>
                Cancel
              </Button>
            </Flex.Item>
          </Flex>
        </Modal>
      )}

      {open && !!team && (
        <MessageModal
          label={`Reason for requesting a ${team.name}`}
          notice="Central Command checks every request against station records. Unwarranted requests are refused."
          icon="hands-helping"
          buttonText="Send Request"
          onBack={() => setTeam(null)}
          onSubmit={(reason) => {
            act('maverickRequestSupport', { team: team.id, reason });
            close();
          }}
        />
      )}
    </>
  );
}
