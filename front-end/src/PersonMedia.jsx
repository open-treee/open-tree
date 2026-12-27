import { useEffect, useId, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import MediaItems from './MediaItems';
import PersonPhotos from './PersonPhotos';
import TabList from './TabList';
import { mediaKinds, withSavedItem } from './mediaKinds';
import { panelElementId, tabElementId } from './tabs';
import './PersonMedia.css';

const photoTab = 'photo';

function PersonMedia({ personId }) {
  const id = useId();
  const [selected, setSelected] = useState(photoTab);
  const [photoCount, setPhotoCount] = useState();
  const [items, setItems] = useState(null);
  const [error, setError] = useState('');
  const personPath = `/api/people/${personId}`;
  const path = `${personPath}/media_items`;

  useEffect(() => {
    const controller = new AbortController();
    axios.get(path, { signal: controller.signal })
      .then(({ data }) => setItems(data))
      .catch(() => {
        if (!controller.signal.aborted) setError('Could not load the media. Refresh the page.');
      });
    return () => controller.abort();
  }, [path]);

  const itemsOf = (kind) => items?.filter((item) => item.kind === kind);
  const tabs = [
    { id: photoTab, label: 'Photo', count: photoCount },
    ...mediaKinds.map(({ kind, label }) => ({ id: kind, label, count: itemsOf(kind)?.length })),
  ];
  const panelProps = (tabId) => ({
    id: panelElementId(id, tabId),
    role: 'tabpanel',
    'aria-labelledby': tabElementId(id, tabId),
    hidden: tabId !== selected,
  });

  return (
    <section className="person-page-card person-media" id="media">
      <h2>Media</h2>
      <TabList id={id} label="Kind of media" tabs={tabs} selected={selected} onSelect={setSelected} />
      <div {...panelProps(photoTab)}>
        <PersonPhotos basePath={personPath} startExpanded onCountChange={setPhotoCount} />
      </div>
      {mediaKinds.map((mediaKind) => (
        <div key={mediaKind.kind} {...panelProps(mediaKind.kind)}>
          {error && <p className="import-modal-error" role="alert">{error}</p>}
          {!error && !items && <p className="person-action-note" role="status">Loading…</p>}
          {items && mediaKind.kind === selected && (
            <MediaItems
              mediaKind={mediaKind}
              items={itemsOf(mediaKind.kind)}
              path={path}
              onSaved={(saved) => setItems((current) => withSavedItem(current, saved))}
              onDeleted={(deletedId) => setItems((current) => current.filter((item) => item.id !== deletedId))}
            />
          )}
        </div>
      ))}
    </section>
  );
}

PersonMedia.propTypes = {
  personId: PropTypes.string.isRequired,
};

export default PersonMedia;
