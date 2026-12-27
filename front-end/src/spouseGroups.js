// A person with several couples is drawn once: the couples that share them become one node
// (`attributes.spouses`), and each child keeps `spouseIndex`, the couple it came from.
// Node ids stay the server's couple ids; the first couple's id names the group.
// At the top of the tree every couple shows in full. Deeper down (`cascade`) only the last
// couple shows with its children, and the earlier partners are stacked behind the last one.

const people = (node) => ['man', 'woman']
  .map((role) => ({ role, person: node.attributes?.[role] }))
  .filter(({ person }) => person?.person_id);

const nativeOf = (node) => people(node).find(({ person }) => person.native)?.person.person_id;

const shares = (node, personId) => people(node).some(({ person }) => person.person_id === personId);

const sharedPerson = (a, b) => people(a).find(({ person }) => shares(b, person.person_id))?.person.person_id;

const asGroup = (couples, personId, cascade) => {
  const native = people(couples[0]).find(({ person }) => person.person_id === personId);
  const partnerOf = (couple) => people(couple).find(({ person }) => person.person_id !== personId);
  const front = couples.findLast(partnerOf);
  // A cascade shows the front couple's children and those with no other known parent.
  const shown = (couple) => !cascade || couple === front || !partnerOf(couple);
  const children = couples.flatMap((couple, spouseIndex) => (
    (couple.children || []).filter((child) => shown(couple) || child.attributes?.unknown_parent)
      .map((child) => ({ ...child, spouseIndex }))
  ));
  if (!front) {
    return { ...couples[0], ...(children.length && { children }) };
  }
  return {
    id: couples[0].id,
    attributes: {
      spouses: {
        cascade,
        native: { ...native, couple: couples[0] },
        partners: couples.map((couple) => ({ ...partnerOf(couple), couple })),
      },
    },
    ...(children.length && { children }),
  };
};

// ponytail: only neighbouring couples merge, and a group has one shared person, so in a chain
// (Maria + Ivan, Ivan + Anna, Anna + Boris) Anna still shows twice.
const groupSiblings = (children, cascade) => {
  const groups = [];
  children.forEach((child) => {
    const last = groups.at(-1);
    const personId = last && (last.personId ?? sharedPerson(last.couples[0], child));
    const native = nativeOf(child);
    if (personId && shares(child, personId) && (!native || native === personId)) {
      last.personId = personId;
      last.couples.push(child);
    } else {
      groups.push({ couples: [child], personId: native });
    }
  });
  return groups.map(({ couples, personId }) => (couples.length > 1 ? asGroup(couples, personId, cascade) : couples[0]));
};

export const groupSpouses = (node) => {
  if (!node?.children?.length) {
    return node;
  }
  const children = groupSiblings(node.children, !node.attributes?.partners).map(groupSpouses);
  // The server's unseen partners node is not needed once its couples form one group.
  if (node.attributes?.partners && children.length === 1) {
    return children[0];
  }
  return { ...node, children };
};

// Cards left to right: the first partner, the shared person, then the other partners.
// A couple with no partner (children with one known parent) adds no card.
export const spouseSlots = ({ native, partners }) => {
  const cards = partners.map((partner, index) => ({ ...partner, spouseIndex: index })).filter(({ person }) => person);
  return [...cards.slice(0, 1), native, ...cards.slice(1)];
};

// The cascade: the last couple in front, as an ordinary couple card, and the earlier partners
// behind the last partner, nearest first (only those with a known partner).
export const cascadeCards = ({ native, partners }) => {
  const known = partners.filter(({ person }) => person);
  const front = known.at(-1);
  return { native: { ...native, couple: front.couple }, front, behind: known.slice(0, -1).reverse() };
};

export const cardWidth = 90;
const cardStep = 94;
const nativeOffset = 44;
const center = 0;
const half = 0.5;
const cardSide = (role) => role === 'man' ? -cardStep * half : cardStep * half;

export const grandparentX = ({ spouses, man, woman }, { grandparent_id: personId, partner_id: partnerId }) => {
  if (spouses && !spouses.cascade) {
    const slots = spouseSlots(spouses);
    const slot = (id) => slots.find(({ person }) => person.person_id === id);
    const grandparent = slot(personId);
    const partner = partnerId && slot(partnerId);
    if (partner) return linkSourceX(spouses, grandparent.spouseIndex ?? partner.spouseIndex);
    return slotX(slots.indexOf(grandparent), slots.length) + cardWidth * half;
  }
  if (spouses) {
    const { native, front } = cascadeCards(spouses);
    if (partnerId) return native.role === 'man' ? nativeOffset : -nativeOffset;
    if (native.person.person_id === personId) return center;
    return front.role === 'man' ? -cardStep : cardStep;
  }
  if (!man || !woman) return center;
  const offset = man.native ? nativeOffset : woman.native ? -nativeOffset : center;
  if (partnerId && (man.person_id === partnerId || woman.person_id === partnerId)) return offset;
  return offset + cardSide(man.person_id === personId ? 'man' : 'woman');
};

export const slotX = (index, count) => cardStep * index - (cardStep / 2) * count + 2;

// Where a child's line leaves the group: between the shared person and a partner next to them,
// from a farther partner's own card, or from the shared person when the other parent is unknown.
export const linkSourceX = (spouses, spouseIndex) => {
  if (spouses.cascade) {
    return 0;
  }
  const slots = spouseSlots(spouses);
  const nativeIndex = slots.indexOf(slots.find((slot) => slot.spouseIndex === undefined));
  const index = slots.findIndex((slot) => slot.spouseIndex === spouseIndex);
  const center = (slot) => slotX(slot, slots.length) + cardWidth / 2;
  if (index === -1) {
    return center(nativeIndex);
  }
  if (Math.abs(index - nativeIndex) === 1) {
    return (center(index) + center(nativeIndex)) / 2;
  }
  return center(index);
};
