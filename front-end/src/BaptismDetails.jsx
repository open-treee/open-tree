import { useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import BaptismFields from './BaptismFields';
import { baptismFormFrom, baptismPayload, hasBaptismInfo, lessLabel, moreLabel } from './baptism';
import { formatPersonDate } from './relativeActions';
import { personPagePath } from './familyTreeSelection';
import { useRequest } from './useRequest';

function GodparentName({ godparent }) {
  if (godparent.id && !godparent.deleted) {
    return <a href={personPagePath(godparent.id)}>{godparent.name}</a>;
  }
  return <span>{godparent.name}{godparent.deleted ? ' (deleted)' : ''}</span>;
}

GodparentName.propTypes = {
  godparent: PropTypes.shape({
    id: PropTypes.string,
    name: PropTypes.string.isRequired,
    deleted: PropTypes.bool,
  }).isRequired,
};

function BaptismDetails({ person, editable, onSaved }) {
  const [expanded, setExpanded] = useState(false);
  const [form, setForm] = useState(() => baptismFormFrom(person));
  const { isSaving, error, send } = useRequest();
  const present = hasBaptismInfo(person);

  const save = (event) => {
    event.preventDefault();
    send(async () => {
      await axios.patch(`/api/people/${person.id}`, { person: baptismPayload(form) });
      await onSaved();
      setExpanded(false);
    });
  };

  if (!present && !editable) return null;

  return (
    <section className="baptism-view">
      {present && !expanded && (
        <dl>
          {person.baptism_date && (
            <div className="person-fact">
              <dt>Baptism date</dt>
              <dd className="person-fact-value">{formatPersonDate(person.baptism_date)}</dd>
            </div>
          )}
          {person.baptism_place && (
            <div className="person-fact">
              <dt>Baptism place</dt>
              <dd className="person-fact-value">{person.baptism_place}</dd>
            </div>
          )}
          {person.godparents?.length > 0 && (
            <div className="person-fact">
              <dt>Godparents</dt>
              <dd className="person-fact-value">
                {person.godparents.map((godparent, index) => (
                  <span key={godparent.id || `${godparent.name}-${index}`}>
                    {index > 0 && ', '}
                    <GodparentName godparent={godparent} />
                  </span>
                ))}
              </dd>
            </div>
          )}
        </dl>
      )}
      {editable && (
        <>
          <button
            type="button"
            className="baptism-more"
            aria-expanded={expanded}
            onClick={() => {
              setForm(baptismFormFrom(person));
              setExpanded((open) => !open);
            }}
          >
            {expanded ? lessLabel : moreLabel}
          </button>
          {expanded && (
            <form className="person-action-form person-fact-form" onSubmit={save}>
              <BaptismFields
                value={form}
                onChange={setForm}
                excludePersonId={person.id}
                isSaving={isSaving}
                hideToggle
              />
              {error && <p className="person-action-error" role="alert">{error}</p>}
              <div className="person-fact-buttons">
                <button type="submit" className="import-modal-primary" disabled={isSaving}>
                  {isSaving ? 'Saving…' : 'Save'}
                </button>
              </div>
            </form>
          )}
        </>
      )}
    </section>
  );
}

BaptismDetails.propTypes = {
  person: PropTypes.shape({
    id: PropTypes.string.isRequired,
    baptism_date: PropTypes.string,
    baptism_place: PropTypes.string,
    godparents: PropTypes.array,
  }).isRequired,
  editable: PropTypes.bool,
  onSaved: PropTypes.func,
};

export default BaptismDetails;
