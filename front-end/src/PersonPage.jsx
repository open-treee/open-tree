import { useCallback, useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import AvatarEditor from './AvatarEditor';
import BaptismDetails from './BaptismDetails';
import axios from './axiosConfig';
import EditableFact from './EditableFact';
import Icon from './Icon';
import PersonAvatar from './PersonAvatar';
import PersonFacts from './PersonFacts';
import PersonMedia from './PersonMedia';
import { personPagePath, personTreePath } from './familyTreeSelection';
import { personFacts } from './factFields';
import { formatPersonDate, lifeYears } from './relativeActions';
import './PersonPage.css';

const NOT_FOUND = 404;
const profileAvatarSize = 128;
const relativeAvatarSize = 44;
const duplicateAvatarSize = 56;

const roles = {
  parent: { male: 'Father', female: 'Mother', unknown: 'Parent' },
  spouse: { male: 'Husband', female: 'Wife', unknown: 'Spouse' },
  child: { male: 'Son', female: 'Daughter', unknown: 'Child' },
  grandchild: { male: 'Grandson', female: 'Granddaughter', unknown: 'Grandchild' },
  godchild: { male: 'Godson', female: 'Goddaughter', unknown: 'Godchild' },
};

const shortUrl = (url) => url.replace(/^https?:\/\/(www\.)?/, '').replace(/\/$/, '');
const link = (url) => <a key={url} href={url} target="_blank" rel="noreferrer">{shortUrl(url)}</a>;
const links = (urls) => urls.length > 0 && urls.map(link);
const marriageYears = ({ wedding_date: start, marriage_end_date: end }) => (
  start || end ? `Married ${[start || '?', end].filter(Boolean).map(formatPersonDate).join(' – ')}` : ''
);

const genderNames = { male: 'Male', female: 'Female' };

const factDisplay = {
  text: (value) => value,
  url: (value) => value && link(value),
  tel: (value) => value && <a href={`tel:${value}`}>{value}</a>,
  gender: (value) => genderNames[value],
  date: formatPersonDate,
  links: (value) => links(value),
  flag: (value) => (value ? 'Yes' : 'No'),
};

function RelativeCards({ people, role, noteFor = () => '' }) {
  return (
    <ul className="relative-cards">
      {people.map((person) => (
        <li key={person.id}>
          <a href={personPagePath(person.id)}>
            <PersonAvatar url={person.avatar_url} name={person.name} size={relativeAvatarSize} />
            <span>
              <strong>{person.name}</strong>
              <small>{[roles[role][person.gender || 'unknown'], lifeYears(person), noteFor(person)].filter(Boolean).join(' · ')}</small>
            </span>
          </a>
        </li>
      ))}
    </ul>
  );
}

RelativeCards.propTypes = {
  people: PropTypes.arrayOf(PropTypes.shape({ id: PropTypes.string.isRequired, name: PropTypes.string.isRequired })).isRequired,
  role: PropTypes.oneOf(Object.keys(roles)).isRequired,
  noteFor: PropTypes.func,
};

function Family({ profile: { parents, marriages, children, grandchildren, godchildren = [] } }) {
  const branches = [
    ...children.map((child) => ({ key: child.id, title: child.name, people: grandchildren.filter((person) => person.parent_id === child.id) })),
    { key: 'unknown', title: 'Parent unknown', people: grandchildren.filter((person) => !person.parent_id) },
  ].filter(({ people }) => people.length);

  return (
    <section className="person-page-card" id="family">
      <h2>Family</h2>
      {!parents.length && !marriages.length && !children.length && !grandchildren.length && !godchildren.length && (
        <p className="person-action-note">No relatives in the tree yet.</p>
      )}
      {parents.length > 0 && <><h3>Parents</h3><RelativeCards people={parents} role="parent" /></>}
      {marriages.length > 0 && <><h3>Married to</h3><RelativeCards people={marriages} role="spouse" noteFor={marriageYears} /></>}
      {children.length > 0 && <><h3>Children <span>{children.length}</span></h3><RelativeCards people={children} role="child" /></>}
      {godchildren.length > 0 && <><h3>Godchildren <span>{godchildren.length}</span></h3><RelativeCards people={godchildren} role="godchild" /></>}
      {branches.length > 0 && (
        <>
          <h3>Grandchildren <span>{grandchildren.length}</span></h3>
          {branches.map(({ key, title, people }) => (
            <div className="grandchildren-branch" key={key}>
              <h4>{title}</h4>
              <RelativeCards people={people} role="grandchild" />
            </div>
          ))}
        </>
      )}
    </section>
  );
}

Family.propTypes = {
  profile: PropTypes.shape({
    parents: PropTypes.array.isRequired,
    marriages: PropTypes.array.isRequired,
    children: PropTypes.array.isRequired,
    grandchildren: PropTypes.array.isRequired,
    godchildren: PropTypes.array,
  }).isRequired,
};

function Duplicates({ people }) {
  return (
    <section className="person-page-card" id="duplicates">
      <h2>Possible duplicates {people.length > 0 && <span>{people.length}</span>}</h2>
      {!people.length && <p className="person-action-note">No one else in the tree has a similar name and the same birth date.</p>}
      <ul className="duplicate-cards" hidden={!people.length}>
        {people.map((person) => (
          <li key={person.id}>
            <PersonAvatar url={person.avatar_url} name={person.name} size={duplicateAvatarSize} />
            <div>
              <a href={personPagePath(person.id)} target="_blank"><strong>{person.name}</strong></a>
              <span className={`duplicate-reason ${person.same_birth_date ? 'duplicate-reason--strong' : ''}`}>
                {person.same_birth_date ? 'Similar name, same birth date' : 'Same name, birth date not known'}
              </span>
              {person.shared_relatives.length > 0 && (
                <span className="duplicate-reason duplicate-reason--strong">Same relatives: {person.shared_relatives.join(', ')}</span>
              )}
              <PersonFacts person={person} />
              <a href={personTreePath(person.id)} target="_blank">Show in tree</a>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}

Duplicates.propTypes = {
  people: PropTypes.arrayOf(PropTypes.shape({
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    same_birth_date: PropTypes.bool.isRequired,
    shared_relatives: PropTypes.arrayOf(PropTypes.string).isRequired,
  })).isRequired,
};

function PersonPage({ personId }) {
  const [profile, setProfile] = useState(null);
  const [error, setError] = useState('');
  const person = profile?.person;

  const load = useCallback((signal) => (
    axios.get(`/api/people/${personId}/profile`, { signal })
      .then(({ data }) => {
        setProfile(data);
        setError('');
        document.title = data.person.name;
      })
      .catch((loadError) => {
        if (signal?.aborted) return;
        setError(loadError.response?.status === NOT_FOUND ? 'This person is not in the tree.' : 'Could not load this person. Refresh the page.');
      })
  ), [personId]);

  useEffect(() => {
    const controller = new AbortController();
    load(controller.signal);
    return () => controller.abort();
  }, [load]);

  const saveFact = (field) => async (value) => {
    await axios.patch(`/api/people/${personId}`, { person: { [field]: value } });
    await load();
  };

  const saveAvatar = async (file) => {
    const form = new FormData();
    form.append('person[avatar]', file);
    await axios.patch(`/api/people/${personId}`, form);
    await load();
  };

  const saveWedding = (coupleId) => async (value) => {
    await axios.patch(`/api/people/${personId}/couples/${coupleId}`, { couple: { start_date: value } });
    await load();
  };

  return (
    <div className="person-page">
      <nav className="person-page-bar">
        <a href={personTreePath(personId)}><Icon name="back" />Family tree</a>
        {person && !person.deleted && <a className="import-modal-primary" href={`${personTreePath(personId)}&edit=1`}>Edit in tree</a>}
      </nav>
      {error && <p className="person-page-message" role="alert">{error}</p>}
      {!error && !person && <p className="person-page-message" role="status">Loading…</p>}
      {person && (
        <main className="person-page-content">
          <header className="person-page-card person-page-profile">
            {person.deleted
              ? <PersonAvatar url={person.avatar_url} name={person.name} size={profileAvatarSize} />
              : <AvatarEditor url={person.avatar_url} name={person.name} size={profileAvatarSize} onSave={saveAvatar} />}
            <h1>{person.name}</h1>
            <p>{lifeYears(person)}</p>
            {person.deleted && <p className="import-modal-error">Deleted from the tree</p>}
            <nav aria-label="On this page">
              <a href="#family">Family</a>
              <a href="#duplicates">Possible duplicates {profile.duplicates.length > 0 && <span>{profile.duplicates.length}</span>}</a>
              {!person.deleted && <a href="#media">Media</a>}
            </nav>
            <dl>
              {personFacts(person).map(({ field, label, kind }) => (
                <EditableFact
                  key={field}
                  label={label}
                  kind={kind}
                  value={person[field]}
                  onSave={person.deleted ? undefined : saveFact(field)}
                >
                  {factDisplay[kind](person[field])}
                </EditableFact>
              ))}
              {profile.marriages.map((spouse) => (
                <EditableFact
                  key={spouse.couple_id}
                  label={`Wedding with ${spouse.name}`}
                  kind="date"
                  value={spouse.wedding_date}
                  onSave={person.deleted ? undefined : saveWedding(spouse.couple_id)}
                >
                  {factDisplay.date(spouse.wedding_date)}
                </EditableFact>
              ))}
            </dl>
            <BaptismDetails
              person={person}
              editable={!person.deleted}
              onSaved={() => load()}
            />
          </header>
          <div className="person-page-sections">
            <Family profile={profile} />
            <Duplicates people={profile.duplicates} />
            {!person.deleted && <PersonMedia person={person} />}
          </div>
        </main>
      )}
    </div>
  );
}

PersonPage.propTypes = {
  personId: PropTypes.string.isRequired,
};

export default PersonPage;
