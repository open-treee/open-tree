import test from 'node:test';
import assert from 'node:assert/strict';
import {
  buildRelativePayload,
  buildReplacementPayload,
  dateInputValue,
  findPersonNode,
  isDeceased,
  lifeYears,
  formatPersonDate,
  formatTreePersonName,
  inheritedLastName,
  isDeletedCouple,
  isEmptyCouple,
  isWomanRelationship,
  normalizePersonDate,
  personFormFrom,
  buildContactPayload,
  buildAuthorshipPayload,
  personActions,
  parentChoices,
  buildPersonPayload,
  buildPartnerPayload,
  buildRelationCouplePayload,
  buildNewPersonPayload,
} from './relativeActions.js';

test('builds a trimmed relative request for the selected person', () => {
  assert.deepEqual(
    buildRelativePayload({
      personRole: 'woman',
      relationship: 'brother',
      person: {
        firstName: '  Alex  ',
        lastName: ' Smith ',
        maidenName: ' Original ',
        birthDate: ' 1984 ',
        endDate: '',
      },
    }),
    {
      person_role: 'woman',
      relationship: 'brother',
      person: {
        first_name: 'Alex',
        last_name: 'Smith',
        birth_date: '1984',
        end_date: '',
        baptism_date: '',
        baptism_place: '',
        godparents: [],
      },
    },
  );
});

test('prefills the editor from a tree person while keeping missing values editable', () => {
  assert.deepEqual(personFormFrom({ first_name: 'Anna', maiden_name: 'Brown', birth_date: '1984' }), {
    firstName: 'Anna',
    lastName: '',
    thirdName: '',
    maidenName: 'Brown',
    birthDate: '1984',
    endDate: '',
    adopted: false,
    deceased: false,
    city: '',
    birthPlace: '',
    phone: '',
    instagramUrls: '',
    facebookUrls: '',
    odnoklassnikiUrls: '',
    telegramUrl: '',
    createdById: '',
    editedById: '',
    baptismDate: '',
    baptismPlace: '',
    godparents: [],
  });
});

test('round-trips trimmed contacts between the person and the form', () => {
  const person = {
    phone: '+7 900',
    instagram_urls: ['https://instagram.com/anna_old', 'https://instagram.com/anna'],
    facebook_urls: ['https://facebook.com/anna.old', 'https://www.facebook.com/profile.php?id=100'],
    odnoklassniki_urls: ['https://ok.ru/profile/100', 'https://ok.ru/anna.petrova'],
    telegram_url: 'https://t.me/anna',
  };
  const form = personFormFrom(person);

  assert.deepEqual(buildContactPayload({ ...form, phone: ' +7 900 ' }), person);
});

test('round-trips the admins who created and edited the person', () => {
  const form = personFormFrom({ created_by_id: 1, edited_by_id: null });

  assert.deepEqual(buildAuthorshipPayload(form), { created_by_id: '1', edited_by_id: '' });
});

test('shows full saved dates in a native date picker without guessing partial dates', () => {
  assert.equal(dateInputValue('15 FEB 1973'), '1973-02-15');
  assert.equal(dateInputValue('2020-12-31'), '2020-12-31');
  assert.equal(dateInputValue('1950'), '');
  assert.equal(dateInputValue('31 FEB 1973'), '');
});

test('keeps a year-only end date when editing a person', () => {
  const person = personFormFrom({ first_name: 'Anna', end_date: '1987' });
  assert.equal(person.endDate, '1987');
  assert.equal(buildReplacementPayload({ role: 'woman', person, pair: {} }).woman.end_date, '1987');
});

test('round-trips date precision with numeric and named months', () => {
  for (const [input, expected] of [
    ['1987', '1987'],
    ['05.1987', '1987-05'],
    ['1987-05', '1987-05'],
    ['май 1987', '1987-05'],
    ['15 мая 1987', '1987-05-15'],
    [' 15 МАЙ 1987 ', '1987-05-15'],
    ['15.5.1987', '1987-05-15'],
    ['1987-05-15', '1987-05-15'],
    ['FEB 1973', '1973-02'],
    ['15 February 1973', '1973-02-15'],
    ['15 фев. 1973', '1973-02-15'],
    ['травень 1987', '1987-05'],
    ['15 травня 1987', '1987-05-15'],
    ['29.02.2000', '2000-02-29'],
    ['', ''],
  ]) {
    assert.equal(normalizePersonDate(input), expected, input);
    assert.equal(normalizePersonDate(formatPersonDate(input)), expected, input);
  }
});

test('rejects impossible dates and missing years', () => {
  for (const input of ['31.04.1987', '29.02.1900', '1987-00', '1987-13', '00.05.1987', '0000', 'May', '15 May', 'Mayday 1987']) {
    assert.equal(normalizePersonDate(input), null, input);
  }
});

test('saves partial dates consistently when creating or editing a person', () => {
  const person = personFormFrom({ first_name: 'Anna', birth_date: 'MAY 1950', end_date: '1987' });
  assert.equal(person.birthDate, '05.1950');
  assert.equal(buildReplacementPayload({ role: 'woman', person, pair: {} }).woman.birth_date, '1950-05');
  assert.deepEqual(buildRelativePayload({ personRole: 'man', relationship: 'daughter', person }).person, {
    first_name: 'Anna', last_name: '', maiden_name: '', birth_date: '1950-05', end_date: '1987',
    baptism_date: '', baptism_place: '', godparents: [],
  });
  assert.equal(formatPersonDate('ABT 1950'), 'ABT 1950');
});

test('includes a trimmed maiden name when creating a woman relative', () => {
  assert.deepEqual(
    buildRelativePayload({
      personRole: 'man',
      relationship: 'sister',
      person: {
        firstName: ' Anna ',
        lastName: ' Smith ',
        maidenName: ' Brown ',
        birthDate: '',
        endDate: '',
      },
    }),
    {
      person_role: 'man',
      relationship: 'sister',
      person: {
        first_name: 'Anna',
        last_name: 'Smith',
        maiden_name: 'Brown',
        birth_date: '',
        end_date: '',
        baptism_date: '',
        baptism_place: '',
        godparents: [],
      },
    },
  );
});

test('identifies relationships that create a woman', () => {
  assert.equal(isWomanRelationship('mother'), true);
  assert.equal(isWomanRelationship('sister'), true);
  assert.equal(isWomanRelationship('daughter'), true);
  assert.equal(isWomanRelationship('father'), false);
});

test('prefills the father last name for children and a wife in its feminine form', () => {
  const couple = { man: { last_name: ' Иванов ' }, woman: { last_name: 'Озан' } };

  assert.equal(inheritedLastName(couple, 'son'), 'Иванов');
  assert.equal(inheritedLastName(couple, 'daughter'), 'Иванова');
  assert.equal(inheritedLastName(couple, 'wife'), 'Иванова');
  assert.equal(inheritedLastName({ man: { last_name: 'Липовский' } }, 'daughter'), 'Липовская');
  assert.equal(inheritedLastName({ man: { last_name: 'Озан' } }, 'daughter'), 'Озан');
  assert.equal(inheritedLastName(couple, 'brother'), 'Иванов');
  assert.equal(inheritedLastName(couple, 'sister'), 'Иванова');
  assert.equal(inheritedLastName({ woman: { last_name: 'Иванова' } }, 'son'), '');
  assert.equal(inheritedLastName({ man: { last_name: 'Иванов', deleted: true } }, 'wife'), '');
});

test('treats a node without a living person as a deleted couple', () => {
  assert.equal(isDeletedCouple({ man: { deleted: true }, woman: { deleted: true } }), true);
  assert.equal(isDeletedCouple({ man: { deleted: true } }), true);
});

test('keeps an individual deleted card beside a living partner', () => {
  assert.equal(
    isDeletedCouple({ man: { deleted: true }, woman: { first_name: 'Anna' } }),
    false,
  );
});

test('identifies an empty parent couple without treating deleted people as empty', () => {
  assert.equal(isEmptyCouple({ man_parent_id: null, woman_parent_id: null }), true);
  assert.equal(isEmptyCouple({ man: { first_name: 'John' } }), false);
  assert.equal(isEmptyCouple({ woman: { deleted: true } }), false);
});

test('builds attributes for one replacement person', () => {
  assert.deepEqual(
    buildReplacementPayload({
      role: 'man',
      person: {
        firstName: ' New ',
        lastName: ' Husband ',
        maidenName: ' Ignored ',
        birthDate: ' 1970 ',
        endDate: '',
      },
      pair: {},
    }),
    {
      man: { first_name: 'New', last_name: 'Husband', birth_date: '1970', end_date: '' },
    },
  );
});

test('includes a maiden name when replacing a wife', () => {
  assert.deepEqual(
    buildReplacementPayload({
      role: 'woman',
      person: {
        firstName: ' Anna ',
        lastName: ' Smith ',
        maidenName: ' Brown ',
        birthDate: ' 1970 ',
        endDate: '',
      },
      pair: {},
    }),
    {
      woman: { first_name: 'Anna', last_name: 'Smith', maiden_name: 'Brown', birth_date: '1970', end_date: '' },
    },
  );
});

test('only restores populated people when replacing a deleted couple', () => {
  assert.deepEqual(
    buildReplacementPayload({
      role: null,
      person: {},
      pair: {
        manFirstName: 'John',
        manLastName: '',
        womanFirstName: 'Anna',
        womanLastName: 'Smith',
        womanMaidenName: 'Brown',
      },
    }),
    {
      man: { first_name: 'John', last_name: '' },
      woman: { first_name: 'Anna', last_name: 'Smith', maiden_name: 'Brown' },
    },
  );
});

test('keeps long names inside a tree person card', () => {
  assert.equal(formatTreePersonName('Replacement Woman'), 'Replaceme…');
  assert.equal(formatTreePersonName('Alexander', true), 'Alexa…');
});

test('always offers another partner, even when the person already has one', () => {
  assert.deepEqual(personActions, [
    'father', 'mother', 'brother', 'sister', 'son', 'daughter', 'male_ancestor', 'female_ancestor', 'partner',
  ]);
});

test('links a possible ancestor by person id', () => {
  assert.deepEqual(buildRelativePayload({ personRole: 'woman', relationship: 'female_ancestor', existingAncestorId: 'anna' }), {
    person_role: 'woman',
    relationship: 'female_ancestor',
    existing_ancestor_id: 'anna',
  });
});

const ivan = {
  id: 'ivan',
  first_name: 'Ivan',
  couples: [{ partner: { id: 'anna', first_name: 'Anna' } }, { partner: { id: 'olga', first_name: 'Olga' } }, { partner: null }],
};
const anna = { id: 'anna', first_name: 'Anna', couples: [{ partner: ivan }, { partner: { id: 'petr', first_name: 'Petr' } }] };

test('offers every couple of a parent and the parent alone, never one silently', () => {
  assert.deepEqual(
    parentChoices({ father: ivan }).map(({ key, label }) => [key, label]),
    [['ivan|anna', 'Ivan & Anna'], ['ivan|olga', 'Ivan & Olga'], ['ivan|', 'Ivan only']],
  );
});

test('offers siblings the same parents, half-sibling couples, and each parent alone', () => {
  assert.deepEqual(
    parentChoices({ father: ivan, mother: anna }).map(({ key }) => key),
    ['ivan|anna', 'ivan|olga', 'petr|anna', 'ivan|', '|anna'],
  );
});

test('creates a child with the chosen parents, or with one unknown', () => {
  const person = { firstName: ' Boris ', lastName: 'Ivanov', maidenName: '', birthDate: '2001', endDate: '' };
  const [withOlga, ivanOnly] = [parentChoices({ father: ivan })[1], parentChoices({ father: ivan })[2]];

  assert.deepEqual(buildPersonPayload({ relationship: 'son', person, parents: withOlga }), {
    person: {
      first_name: 'Boris', last_name: 'Ivanov', birth_date: '2001', end_date: '', gender: 'male',
      father_id: 'ivan', mother_id: 'olga',
      baptism_date: '', baptism_place: '', godparents: [],
    },
  });
  assert.equal(buildPersonPayload({ relationship: 'daughter', person, parents: ivanOnly }).person.mother_id, '');
  assert.equal(buildPersonPayload({ relationship: 'daughter', person, parents: ivanOnly }).person.gender, 'female');
});

test('pairs with an existing person by id, or creates the partner', () => {
  const person = { firstName: 'Olga', lastName: '', maidenName: ' Petrova ', birthDate: '', endDate: '' };

  assert.deepEqual(buildPartnerPayload({ partnerRole: 'woman', person, existingPartnerId: 'olga' }), { partner_id: 'olga' });
  assert.deepEqual(buildPartnerPayload({ partnerRole: 'woman', person }), {
    partner: { first_name: 'Olga', last_name: '', birth_date: '', end_date: '', gender: 'female', maiden_name: 'Petrova' },
  });
});

test('creates the selected child as Unknown when its name is blank', () => {
  assert.deepEqual(
    buildRelationCouplePayload({
      relationshipType: 'child', parentRole: 'woman', manName: '', womanName: ' ', womanMaidenName: '',
    }),
    { woman: { first_name: '', maiden_name: '' } },
  );
});

test('omits an unnamed parent when another parent has a name', () => {
  assert.deepEqual(
    buildRelationCouplePayload({
      relationshipType: 'parent', parentRole: 'man', manName: 'Ivan', womanName: '', womanMaidenName: '',
    }),
    { man: { first_name: 'Ivan' } },
  );
});

test('builds a new person with a maiden name only for a woman', () => {
  const person = {
    firstName: ' Anna ',
    lastName: 'Ivanova',
    thirdName: 'Petrovna',
    maidenName: 'Petrova',
    gender: 'female',
    birthDate: '1987',
    endDate: '',
    city: ' Odesa ',
    birthPlace: ' Dilzhyler ',
    profileUrl: 'https://www.instagram.com/anna/',
  };

  assert.deepEqual(buildNewPersonPayload(person), {
    person: {
      first_name: 'Anna',
      last_name: 'Ivanova',
      third_name: 'Petrovna',
      maiden_name: 'Petrova',
      gender: 'female',
      birth_date: '1987',
      end_date: '',
      city: 'Odesa',
      birth_place: 'Dilzhyler',
      baptism_date: '',
      baptism_place: '',
      godparents: [],
      instagram_urls: ['https://www.instagram.com/anna/'],
    },
  });
  assert.equal(buildNewPersonPayload({ ...person, gender: 'male' }).person.maiden_name, undefined);
  assert.deepEqual(
    buildNewPersonPayload({ ...person, profileUrl: ' https://ok.ru/profile/100 ' }).person.odnoklassniki_urls,
    ['https://ok.ru/profile/100'],
  );
  assert.deepEqual(
    buildNewPersonPayload({ ...person, profileUrl: 'https://www.facebook.com/anna.petrova' }).person.facebook_urls,
    ['https://www.facebook.com/anna.petrova'],
  );
});

test('prefills the third name in the editor', () => {
  assert.equal(personFormFrom({ first_name: 'Ivan', third_name: 'Petrovich' }).thirdName, 'Petrovich');
});

test('prefills the city and the place of birth in the editor', () => {
  const form = personFormFrom({ first_name: 'Ivan', city: 'Odesa', birth_place: 'Dilzhyler' });

  assert.equal(form.city, 'Odesa');
  assert.equal(form.birthPlace, 'Dilzhyler');
});

test('finds the couple that shows a person and their role in it', () => {
  const daughter = { id: 'c2', attributes: { woman: { person_id: 'anna' } }, children: [] };
  const tree = { id: 'c1', attributes: { man: { person_id: 'ivan' } }, children: [daughter] };

  assert.deepEqual(findPersonNode(tree, 'anna'), { node: daughter, role: 'woman' });
  assert.deepEqual(findPersonNode(tree, 'ivan'), { node: tree, role: 'man' });
  assert.equal(findPersonNode(tree, 'nobody'), null);
});

test('treats a person with an end date or the deceased mark as deceased', () => {
  assert.equal(isDeceased({ end_date: '1999' }), true);
  assert.equal(isDeceased({ deceased: true, end_date: '' }), true);
  assert.equal(isDeceased({ deceased: false, end_date: ' ' }), false);
  assert.equal(isDeceased(null), false);
});

test('shows the years of a life from dates in any format', () => {
  assert.equal(lifeYears({ birth_date: '18 AUG 1962' }), 'b. 1962');
  assert.equal(lifeYears({ birth_date: '1959-03-10', end_date: '2016-07-18' }), '1959 – 2016');
  assert.equal(lifeYears({ birth_date: '1938-11', deceased: true }), '1938 – ?');
  assert.equal(lifeYears({ end_date: 'ABT 1874' }), '? – 1874');
  assert.equal(lifeYears({ deceased: true }), 'Deceased');
  assert.equal(lifeYears({ birth_date: '25 марта' }), '');
  assert.equal(lifeYears({}), '');
});
