import { useState } from 'react';
import PropTypes from 'prop-types';
import MediaItemCard from './MediaItemCard';
import MediaItemModal from './MediaItemModal';

function MediaItems({ mediaKind, items, path, onSaved, onDeleted }) {
  const [form, setForm] = useState(null);

  return (
    <>
      <button type="button" className="import-modal-primary" onClick={() => setForm({ item: null })}>Add {mediaKind.noun}</button>
      {!items.length && <p className="person-action-note">{mediaKind.empty}</p>}
      <ul className="media-list" data-kind={mediaKind.kind} hidden={!items.length}>
        {items.map((item) => (
          <MediaItemCard key={item.id} item={item} path={path} onEdit={() => setForm({ item })} onDeleted={onDeleted} />
        ))}
      </ul>
      {form && (
        <MediaItemModal mediaKind={mediaKind} item={form.item} path={path} onSaved={onSaved} onClose={() => setForm(null)} />
      )}
    </>
  );
}

MediaItems.propTypes = {
  mediaKind: PropTypes.shape({
    kind: PropTypes.string.isRequired,
    noun: PropTypes.string.isRequired,
    empty: PropTypes.string.isRequired,
  }).isRequired,
  items: PropTypes.arrayOf(PropTypes.shape({ id: PropTypes.number.isRequired })).isRequired,
  path: PropTypes.string.isRequired,
  onSaved: PropTypes.func.isRequired,
  onDeleted: PropTypes.func.isRequired,
};

export default MediaItems;
