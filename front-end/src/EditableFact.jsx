import { useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import Icon from './Icon';
import PersonDateField from './PersonDateField';
import { factKinds } from './factFields';
import { useRequest } from './useRequest';

const choices = {
  flag: [['false', 'No'], ['true', 'Yes']],
  gender: [['', 'Unknown'], ['male', 'Male'], ['female', 'Female']],
};

function FactControl({ label, kind, value, onChange }) {
  if (kind === 'date') return <PersonDateField label={label} value={value} onChange={onChange} />;

  const props = { 'aria-label': label, value, onChange: (event) => onChange(event.target.value) };
  if (choices[kind]) {
    return (
      <select {...props}>
        {choices[kind].map(([choice, name]) => <option key={choice} value={choice}>{name}</option>)}
      </select>
    );
  }
  if (kind === 'links') return <textarea {...props} wrap="off" placeholder="One link per line" />;
  return <input {...props} type={kind} autoComplete="off" placeholder={kind === 'url' ? 'https://…' : undefined} />;
}

FactControl.propTypes = {
  label: PropTypes.string.isRequired,
  kind: PropTypes.oneOf(Object.keys(factKinds)).isRequired,
  value: PropTypes.string.isRequired,
  onChange: PropTypes.func.isRequired,
};

function FactForm({ label, kind, value, onSave, onClose }) {
  const formRef = useRef(null);
  const { toDraft, fromDraft } = factKinds[kind];
  const [draft, setDraft] = useState(() => toDraft(value));
  const { isSaving, error, send } = useRequest();

  useEffect(() => {
    const [control] = formRef.current.elements;
    control.focus();
    control.select?.();
  }, []);

  const save = (event) => {
    event.preventDefault();
    if (draft === toDraft(value)) {
      onClose();
      return;
    }
    send(async () => {
      await onSave(fromDraft(draft));
      onClose();
    });
  };

  return (
    <form
      ref={formRef}
      className="person-action-form person-fact-form"
      aria-busy={isSaving}
      onSubmit={save}
      onKeyDown={(event) => {
        if (event.key === 'Escape' && !isSaving) onClose();
      }}
    >
      <FactControl label={label} kind={kind} value={draft} onChange={setDraft} />
      {error && <p className="person-action-error" role="alert">{error}</p>}
      <div className="person-fact-buttons">
        <button type="submit" className="import-modal-primary" disabled={isSaving}>{isSaving ? 'Saving…' : 'Save'}</button>
        <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={onClose}>Cancel</button>
      </div>
    </form>
  );
}

const factPropTypes = {
  label: PropTypes.string.isRequired,
  kind: PropTypes.oneOf(Object.keys(factKinds)).isRequired,
  value: PropTypes.oneOfType([PropTypes.string, PropTypes.bool, PropTypes.arrayOf(PropTypes.string)]),
  onSave: PropTypes.func,
};

FactForm.propTypes = { ...factPropTypes, onClose: PropTypes.func.isRequired };

function EditableFact({ label, kind, value, onSave, children }) {
  const [isEditing, setIsEditing] = useState(false);
  const buttonRef = useRef(null);
  const wasEditing = useRef(false);

  useEffect(() => {
    if (wasEditing.current && !isEditing) buttonRef.current?.focus();
    wasEditing.current = isEditing;
  }, [isEditing]);

  return (
    <div className="person-fact" data-editing={isEditing}>
      <dt>{label}</dt>
      {!isEditing && onSave && (
        <dd className="person-fact-action">
          <button
            type="button"
            ref={buttonRef}
            aria-label={`${children ? 'Edit' : 'Add'}: ${label}`}
            title={children ? 'Edit' : undefined}
            onClick={() => setIsEditing(true)}
          >
            {children ? <Icon name="edit" /> : 'Add'}
          </button>
        </dd>
      )}
      {isEditing ? (
        <dd className="person-fact-value">
          <FactForm label={label} kind={kind} value={value} onSave={onSave} onClose={() => setIsEditing(false)} />
        </dd>
      ) : children && <dd className="person-fact-value">{children}</dd>}
    </div>
  );
}

EditableFact.propTypes = { ...factPropTypes, children: PropTypes.node };

export default EditableFact;
