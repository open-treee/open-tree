import { useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import { dateInputValue, formatPersonDate, normalizePersonDate } from './relativeActions';

function PersonDateField({ label, value, onChange }) {
  const id = useId();
  const inputRef = useRef(null);
  const pickerRef = useRef(null);
  const initialValue = useRef(value.trim());
  const [showError, setShowError] = useState(false);
  const invalid = normalizePersonDate(value) === null && value.trim() !== initialValue.current;
  const error = 'Enter a year, month and year, or valid full date: 1987, May 1987, 15.05.1987.';

  useEffect(() => {
    inputRef.current.setCustomValidity(invalid ? error : '');
  }, [invalid]);

  return (
    <div className="person-date-field">
      <label htmlFor={id}>{label}</label>
      <div className="person-date-control">
        <input
          id={id}
          ref={inputRef}
          type="text"
          value={value}
          placeholder="1987 · 05.1987 · 15.05.1987"
          autoComplete="off"
          aria-describedby={`${id}-hint`}
          aria-invalid={showError && invalid}
          onChange={(event) => {
            setShowError(false);
            onChange(event.target.value);
          }}
          onBlur={() => {
            setShowError(true);
            if (!invalid) onChange(formatPersonDate(value));
          }}
          onInvalid={() => setShowError(true)}
        />
        <button
          type="button"
          className="person-date-calendar"
          aria-label={`Choose ${label.toLowerCase()} from calendar`}
          title="Choose a full date"
          onClick={() => {
            // Older Safari has no showPicker(); clicking the date input opens its picker there.
            if (pickerRef.current.showPicker) pickerRef.current.showPicker();
            else pickerRef.current.click();
          }}
        >
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden="true">
            <rect x="3" y="5" width="18" height="16" rx="2" />
            <path d="M16 3v4M8 3v4M3 11h18" />
          </svg>
        </button>
        <input
          ref={pickerRef}
          className="person-date-picker"
          type="date"
          value={dateInputValue(value)}
          tabIndex={-1}
          aria-hidden="true"
          onChange={(event) => {
            setShowError(false);
            onChange(formatPersonDate(event.target.value));
          }}
        />
      </div>
      <small id={`${id}-hint`} className={`person-date-hint${showError && invalid ? ' person-date-hint--error' : ''}`}>
        {showError && invalid ? error : 'Month: 05 / May / май / травень. Day and month are optional.'}
      </small>
    </div>
  );
}

PersonDateField.propTypes = {
  label: PropTypes.string.isRequired,
  value: PropTypes.string.isRequired,
  onChange: PropTypes.func.isRequired,
};

export default PersonDateField;
