import type { FeatureChoiced } from '../../base';
import { FeatureDropdownInput } from '../../dropdowns';

export const maverick_combat_appetite: FeatureChoiced = {
  name: 'How much do you like fighting?',
  category: 'GAMEPLAY',
  description: `
    The station's event director reads everyone's answer. A crew that wants
    fights gets more of them, and a crew that would rather hang out gets a
    quieter shift. It never picks you out for trouble on its own.
  `,
  component: FeatureDropdownInput,
};
