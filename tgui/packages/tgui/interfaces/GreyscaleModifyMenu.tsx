import {
  Box,
  Button,
  ColorBox,
  Divider,
  Flex,
  Icon,
  Image,
  Input,
  LabeledList,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type ColorEntry = {
  index: number;
  label?: string; //BUBBER ADDITION - dynamic uniforms
  value: string;
};

type SpriteData = {
  icon_states: string[];
  finished: string;
  steps: SpriteEntry[];
  time_spent: number;
};

type SpriteEntry = {
  layer: string;
  result: string;
  config_name: string;
};

type GreyscaleMenuData = {
  greyscale_config: string;
  colors: ColorEntry[];
  //BUBBER ADDITION START - dynamic uniforms
  full_color_string?: string;
  hide_full_color_string?: boolean;
  component_style?: ComponentStyleData;
  //BUBBER ADDITION END - dynamic uniforms
  sprites: SpriteData;
  generate_full_preview: boolean;
  unlocked: boolean;
  monitoring_files: boolean;
  sprites_dir: string;
  icon_state: string;
  refreshing: boolean;
  preview_reloads?: number; // MAVERICK EDIT - Manual preview reload counter, keys the preview image
};

//BUBBER ADDITION START - dynamic uniforms
type ComponentStyleOption = {
  name: string;
  value: string;
  selected: boolean;
};

type ComponentStyleCore = {
  name: string;
  key: string;
  options: ComponentStyleOption[];
};

type ComponentStyleData = {
  core_components: ComponentStyleCore[];
  accessories: ComponentStyleOption[];
};
//BUBBER ADDITION END - dynamic uniforms

enum Direction {
  North = 'north',
  NorthEast = 'northeast',
  East = 'east',
  SouthEast = 'southeast',
  South = 'south',
  SouthWest = 'southwest',
  West = 'west',
  NorthWest = 'northwest',
}

const DirectionAbbreviation: Record<Direction, string> = {
  [Direction.North]: 'N',
  [Direction.NorthEast]: 'NE',
  [Direction.East]: 'E',
  [Direction.SouthEast]: 'SE',
  [Direction.South]: 'S',
  [Direction.SouthWest]: 'SW',
  [Direction.West]: 'W',
  [Direction.NorthWest]: 'NW',
};

const ConfigDisplay = (props) => {
  const { act, data } = useBackend<GreyscaleMenuData>();
  return (
    <Section title="Designs">
      <LabeledList>
        <LabeledList.Item label="Design Type">
          <Button icon="cogs" onClick={() => act('select_config')} />
          <Input
            value={data.greyscale_config}
            onBlur={(value) =>
              act('load_config_from_string', { config_string: value })
            }
          />
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};
//BUBBER ADDITION START - dynamic uniforms
const ComponentStyleDisplay = (props) => {
  const { act, data } = useBackend<GreyscaleMenuData>();
  const style = data.component_style;

  if (!style) {
    return null;
  }

  return (
    <Section title="Style">
      <LabeledList>
        {style.core_components.map((component) => (
          <LabeledList.Item key={component.key} label={component.name}>
            <Flex wrap>
              {component.options.map((item) => (
                <Flex.Item
                  key={`${component.key}-${item.value}`}
                  mr={0.5}
                  mb={0.5}
                >
                  <Button.Checkbox
                    checked={item.selected}
                    onClick={() =>
                      act('component_style_set_core', {
                        component: component.key,
                        value: item.value,
                      })
                    }
                  >
                    {item.name}
                  </Button.Checkbox>
                </Flex.Item>
              ))}
            </Flex>
          </LabeledList.Item>
        ))}
        {!!style.accessories.length && (
          <LabeledList.Item label="Accessories">
            <Flex wrap>
              {style.accessories.map((item) => (
                <Flex.Item key={item.value} mr={0.5} mb={0.5}>
                  <Button.Checkbox
                    checked={item.selected}
                    onClick={() =>
                      act('component_style_toggle_accessory', {
                        accessory: item.value,
                      })
                    }
                  >
                    {item.name}
                  </Button.Checkbox>
                </Flex.Item>
              ))}
            </Flex>
          </LabeledList.Item>
        )}
      </LabeledList>
    </Section>
  );
};
//BUBBER ADDITION END - dynamic uniforms

const ColorDisplay = (props) => {
  const { act, data } = useBackend<GreyscaleMenuData>();
  const colors = data.colors || [];
  return (
    <Section title="Colors">
      <LabeledList>
        {/* BUBBER EDIT START - dynamic uniforms */}
        {!data.hide_full_color_string && (
          <LabeledList.Item label="Full Color String">
            <Button
              icon="dice"
              onClick={() => act('random_all_colors')}
              tooltip="Randomizes all color groups."
            />
            {!!data.component_style && (
              <Button
                icon="undo"
                onClick={() => act('component_style_reset_all')}
                tooltip="Resets colors and style options to their defaults."
              />
            )}
            <Input
              value={
                data.full_color_string ||
                colors.map((item) => item.value).join('')
              }
              onBlur={(value) =>
                act('recolor_from_string', { color_string: value })
              }
            />
          </LabeledList.Item>
        )}
        {/* BUBBER EDIT END - dynamic uniforms */}
        {colors.map((item) => (
          <LabeledList.Item
            key={`colorgroup${item.index}${item.value}`}
            label={item.label || `Color Group ${item.index}`} //BUBBER EDIT
            color={item.value}
          >
            <ColorBox color={item.value} />{' '}
            <Button
              icon="palette"
              onClick={() => act('pick_color', { color_index: item.index })}
              tooltip="Brings up a color pick window to replace this color group."
            />
            <Button
              icon="dice"
              onClick={() => act('random_color', { color_index: item.index })}
              tooltip="Randomizes the color for this color group."
            />
            {/* BUBBER EDIT START - dynamic uniforms */}
            {!!data.component_style && (
              <Button
                icon="undo"
                onClick={() =>
                  act('component_style_reset_color', {
                    color_index: item.index,
                  })
                }
                tooltip="Resets this color group to its default."
              />
            )}
            {/* BUBBER EDIT END - dynamic uniforms */}
            <Input
              value={item.value}
              width={7}
              onBlur={(value) =>
                act('recolor', { color_index: item.index, new_color: value })
              }
            />
          </LabeledList.Item>
        ))}
      </LabeledList>
    </Section>
  );
};

const PreviewCompassSelect = (props) => {
  return (
    <Box>
      <Stack vertical>
        <Flex>
          <SingleDirection dir={Direction.NorthWest} />
          <SingleDirection dir={Direction.North} />
          <SingleDirection dir={Direction.NorthEast} />
        </Flex>
        <Flex>
          <SingleDirection dir={Direction.West} />
          <Flex.Item grow={1} basis={0}>
            <Button lineHeight={3} m={-0.2} fluid>
              <Icon name="arrows-alt" size={1.5} m="20%" />
            </Button>
          </Flex.Item>
          <SingleDirection dir={Direction.East} />
        </Flex>
        <Flex>
          <SingleDirection dir={Direction.SouthWest} />
          <SingleDirection dir={Direction.South} />
          <SingleDirection dir={Direction.SouthEast} />
        </Flex>
      </Stack>
    </Box>
  );
};

const SingleDirection = (props) => {
  const { dir } = props;
  const { data, act } = useBackend<GreyscaleMenuData>();
  return (
    <Flex.Item grow={1} basis={0}>
      <Button
        tooltip={`Sets the direction of the preview sprite to ${dir}`}
        disabled={`${dir}` === data.sprites_dir}
        textAlign="center"
        onClick={() => act('change_dir', { new_sprite_dir: dir })}
        lineHeight={3}
        m={-0.2}
        fluid
      >
        {DirectionAbbreviation[dir]}
      </Button>
    </Flex.Item>
  );
};

const IconStatesDisplay = (props) => {
  const { data, act } = useBackend<GreyscaleMenuData>();
  return (
    <Section title="Icon States">
      <Flex>
        {/* MAVERICK EDIT - No sprite data while the menu closes - Original: data.sprites.icon_states */}
        {(data.sprites?.icon_states || []).map((item) => (
          <Flex.Item key={item}>
            <Button
              mx={0.5}
              content={item ? item : 'Blank State'}
              disabled={item === data.icon_state}
              onClick={() => act('select_icon_state', { new_icon_state: item })}
            />
          </Flex.Item>
        ))}
      </Flex>
    </Section>
  );
};

// MAVERICK EDIT BEGIN - Preview recovers from failed image loads
// The image retries on its own (fixErrors). Its key changes on a manual reload, which
// remounts it with a fresh retry count. The cell keeps a fixed height so the remount does not
// make the rows below jump. Added the refresh button and null guards on sprites.
const PreviewDisplay = (props) => {
  const { act, data } = useBackend<GreyscaleMenuData>();
  const finished = data.sprites?.finished;
  const steps = data.sprites?.steps;
  return (
    <Section
      title={`Preview (${data.sprites_dir})`}
      buttons={
        <Button
          icon="sync"
          tooltip="Refresh preview"
          onClick={() => act('reload_preview')}
        />
      }
    >
      <Table>
        <Table.Row>
          <Table.Cell width="50%">
            <PreviewCompassSelect />
          </Table.Cell>
          {finished ? (
            <Table.Cell height="8rem" verticalAlign="middle">
              <Image
                key={`${finished}|${data.preview_reloads || 0}`}
                fixErrors
                m={0}
                mx="10%"
                src={finished}
                width="75%"
              />
            </Table.Cell>
          ) : (
            <Table.Cell height="8rem" verticalAlign="middle">
              <Box>
                <Icon name="image" ml="25%" size={5} />
              </Box>
            </Table.Cell>
          )}
        </Table.Row>
      </Table>
      {!!data.unlocked && `Time Spent: ${data.sprites?.time_spent ?? 0}ms`}
      <Divider />
      {!data.refreshing && (
        <Table>
          {!!data.generate_full_preview && !!steps && (
            <Table.Row header>
              <Table.Cell width="50%" textAlign="center">
                Layer Source
              </Table.Cell>
              <Table.Cell width="25%" textAlign="center">
                Step Layer
              </Table.Cell>
              <Table.Cell width="25%" textAlign="center">
                Step Result
              </Table.Cell>
            </Table.Row>
          )}
          {!!data.generate_full_preview &&
            !!steps &&
            steps.map((item) => (
              <Table.Row key={`${item.result}|${item.layer}`}>
                <Table.Cell verticalAlign="middle">
                  {item.config_name}
                </Table.Cell>
                <Table.Cell>
                  <SingleSprite source={item.layer} />
                </Table.Cell>
                <Table.Cell>
                  <SingleSprite source={item.result} />
                </Table.Cell>
              </Table.Row>
            ))}
        </Table>
      )}
    </Section>
  );
};
// MAVERICK EDIT END

const SingleSprite = (props) => {
  const { source } = props;
  return <Image fixErrors src={source} />; // MAVERICK EDIT - Retry failed loads - Original: return <Image src={source} />;
};

// MAVERICK EDIT BEGIN - Centre the loading cog over the window
// Original: <Box height={0} mt="-100%"><Icon name="cog" height={22.7} opacity={0.5} size={25} spin /></Box>
const LoadingAnimation = () => {
  return (
    <Box
      position="fixed"
      top={0}
      left={0}
      right={0}
      bottom={0}
      style={{
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        pointerEvents: 'none',
      }}
    >
      <Icon name="cog" opacity={0.5} size={6} spin />
    </Box>
  );
};
// MAVERICK EDIT END

export const GreyscaleModifyMenu = (props) => {
  const { act, data } = useBackend<GreyscaleMenuData>();
  return (
    <Window title="Color Configuration" width={325} height={800}>
      <Window.Content scrollable>
        <ConfigDisplay />
        {/* BUBBER ADDITION START - dynamic uniforms */}
        <ComponentStyleDisplay />
        {/* BUBBER ADDITION END - dynamic uniforms */}
        <ColorDisplay />
        <IconStatesDisplay />
        <Flex direction="column">
          {!!data.unlocked && (
            <Flex.Item justify="flex-start">
              <Button
                content={
                  <Icon name="file-image-o" spin={data.monitoring_files} />
                }
                tooltip="Continuously checks files for changes and reloads when necessary. WARNING: Very expensive"
                selected={data.monitoring_files}
                onClick={() => act('toggle_mass_refresh')}
                width={1.9}
                mr={-0.2}
              />
              <Button
                content="Refresh Icon File"
                tooltip="Loads the json configuration and icon file fresh from disk. This is useful to avoid restarting the server to see changes. WARNING: Expensive"
                onClick={() => act('refresh_file')}
              />
              <Button
                content="Save Icon File"
                tooltip="Saves the icon to a temp file in tmp/. This is useful if you want to use a generated icon elsewhere or just view a more accurate representation"
                onClick={() => act('save_dmi')}
              />
            </Flex.Item>
          )}
          <Flex.Item>
            <Button
              content="Apply"
              tooltip="Applies changes made to the object this menu was created from."
              color="red"
              onClick={() => act('apply')}
            />
            <Button.Checkbox
              content="Full Preview"
              tooltip="Generates and displays the full sprite generation process instead of just the final output."
              disabled={!data.generate_full_preview && !data.unlocked}
              checked={data.generate_full_preview}
              onClick={() => act('toggle_full_preview')}
            />
          </Flex.Item>
        </Flex>
        <PreviewDisplay />
        {!!data.refreshing && <LoadingAnimation />}
      </Window.Content>
    </Window>
  );
};
