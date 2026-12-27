import PropTypes from 'prop-types';
import { neighbourTab, panelElementId, tabElementId } from './tabs';
import './TabList.css';

function TabList({ id, label, tabs, selected, onSelect, onTabClick }) {
  const handleKeys = (event) => {
    const next = neighbourTab(tabs, selected, event.key);
    if (!next) return;
    event.preventDefault();
    onSelect(next);
    document.getElementById(tabElementId(id, next)).focus();
  };

  return (
    <div className="tab-list" role="tablist" aria-label={label} onKeyDown={handleKeys}>
      {tabs.map((tab) => {
        const isSelected = tab.id === selected;
        return (
          <button
            type="button"
            role="tab"
            key={tab.id}
            id={tabElementId(id, tab.id)}
            aria-selected={isSelected}
            aria-controls={isSelected ? panelElementId(id, tab.id) : undefined}
            tabIndex={isSelected ? undefined : -1}
            onClick={() => {
              onSelect(tab.id);
              onTabClick?.();
            }}
          >
            {tab.label}
            {tab.count !== undefined && <span>{tab.count}</span>}
          </button>
        );
      })}
    </div>
  );
}

TabList.propTypes = {
  id: PropTypes.string.isRequired,
  label: PropTypes.string.isRequired,
  tabs: PropTypes.arrayOf(PropTypes.shape({
    id: PropTypes.string.isRequired,
    label: PropTypes.string.isRequired,
    count: PropTypes.oneOfType([PropTypes.number, PropTypes.string]),
  })).isRequired,
  selected: PropTypes.string.isRequired,
  onSelect: PropTypes.func.isRequired,
  onTabClick: PropTypes.func,
};

export default TabList;
