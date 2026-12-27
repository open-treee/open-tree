import PropTypes from 'prop-types';
import { themePreferences } from './theme';

const optionLabels = {
  system: { icon: '◐', label: 'System', title: 'Match the system appearance' },
  light: { icon: '☀', label: 'Light', title: 'Always use the light theme' },
  dark: { icon: '☾', label: 'Dark', title: 'Always use the dark theme' },
};

function ThemeToggle({ value, onChange, className = '' }) {
  const activeIndex = themePreferences.indexOf(value);

  return (
    <div
      className={`theme-toggle ${className}`.trim()}
      role="radiogroup"
      aria-label="Colour theme"
    >
      <span
        className="theme-toggle-thumb"
        style={{ '--theme-toggle-index': activeIndex }}
        aria-hidden="true"
      />
      {themePreferences.map((preference) => (
        <button
          type="button"
          key={preference}
          role="radio"
          aria-checked={preference === value}
          title={optionLabels[preference].title}
          className={`theme-toggle-option${preference === value ? ' is-active' : ''}`}
          onClick={() => onChange(preference)}
        >
          <span className="theme-toggle-icon" aria-hidden="true">
            {optionLabels[preference].icon}
          </span>
          <span className="theme-toggle-label">{optionLabels[preference].label}</span>
        </button>
      ))}
    </div>
  );
}

ThemeToggle.propTypes = {
  value: PropTypes.oneOf(themePreferences).isRequired,
  onChange: PropTypes.func.isRequired,
  className: PropTypes.string,
};

export default ThemeToggle;
