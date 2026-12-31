import { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import PropTypes from 'prop-types';
import AvatarCropModal from './AvatarCropModal';
import AvatarPhotoPicker from './AvatarPhotoPicker';
import { fieldSelector, openModalSelector } from './domSelectors';
import Icon from './Icon';
import PersonAvatar from './PersonAvatar';
import { useRequest } from './useRequest';

const isImage = ({ type }) => type.startsWith('image/');

function AvatarEditor({ personId, url = null, name, size, onSave, onDelete }) {
  const [isChoosing, setIsChoosing] = useState(false);
  const [chosen, setChosen] = useState(null);
  const { isSaving, error, send } = useRequest();

  useEffect(() => {
    const handlePaste = (event) => {
      const image = [...event.clipboardData.files].find(isImage);
      const isBusy = chosen || (!isChoosing && document.querySelector(openModalSelector));
      if (!image || isBusy || event.target.closest(fieldSelector)) return;
      event.preventDefault();
      setChosen({ source: image });
    };
    document.addEventListener('paste', handlePaste);
    return () => document.removeEventListener('paste', handlePaste);
  }, [isChoosing, chosen]);

  const save = async (cropped) => {
    await onSave(cropped);
    setChosen(null);
    setIsChoosing(false);
  };

  const remove = () => {
    if (window.confirm(`Delete the profile photo of ${name}?`)) send(onDelete);
  };

  return (
    <div className="avatar-editor">
      <button
        type="button"
        title="Choose a photo, or paste an image anywhere on the page"
        aria-haspopup="dialog"
        onClick={() => setIsChoosing(true)}
      >
        <PersonAvatar url={url} name={name} size={size} />
        <span><Icon name="edit" />{url ? 'Change photo' : 'Add photo'}</span>
      </button>
      {url && (
        <button type="button" className="avatar-editor-delete" disabled={isSaving} onClick={remove}>
          {isSaving ? 'Deleting…' : 'Delete photo'}
        </button>
      )}
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {createPortal(
        <>
          {chosen && <AvatarCropModal {...chosen} onCancel={() => setChosen(null)} onSave={save} />}
          {isChoosing && <AvatarPhotoPicker personId={personId} onChoose={setChosen} onClose={() => setIsChoosing(false)} />}
        </>,
        document.body,
      )}
    </div>
  );
}

AvatarEditor.propTypes = {
  personId: PropTypes.string.isRequired,
  url: PropTypes.string,
  name: PropTypes.string.isRequired,
  size: PropTypes.number.isRequired,
  onSave: PropTypes.func.isRequired,
  onDelete: PropTypes.func.isRequired,
};

export default AvatarEditor;
