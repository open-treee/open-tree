import { useEffect } from 'react';
import PropTypes from 'prop-types';
import { refreshFaceScan, resumeFaceScan, startFaceScan, stopFaceScan, useFaceScan } from './faceScan';

function FaceScanStatus({ isFloating = false, isOffer = false }) {
  const { isOn, isReading, counts, error } = useFaceScan();

  useEffect(() => {
    if (isFloating) resumeFaceScan();
    else refreshFaceScan();
  }, [isFloating]);

  if (!counts?.unread && !error) return null;
  if (isFloating && !isOn && !error) return null;
  if (isOffer && isOn) return null;

  const read = counts ? counts.total - counts.unread : 0;
  const progress = counts && `${read.toLocaleString()} of ${counts.total.toLocaleString()} photos`;
  const place = counts?.unread_in_albums ? `, ${counts.unread_in_albums.toLocaleString()} left in albums` : '';
  const activity = isReading ? `Reading faces: ${progress}${place}` : `Faces are being read in another tab: ${progress}`;

  return (
    <div className={`face-scan ${isFloating ? 'face-scan--floating' : ''}`} role="status">
      {error ? <p>{error}</p> : <p>{isOn ? activity : `Faces have been read on ${progress}. People can be found only on these photos.`}</p>}
      {counts && <progress max={counts.total} value={read} aria-label="Photos read" />}
      <button type="button" className="face-scan-toggle" onClick={isOn ? stopFaceScan : startFaceScan}>
        {isOn ? 'Stop' : 'Start reading'}
      </button>
      {isOn && isReading && <small>Keep this tab open. You can stop and continue later.</small>}
    </div>
  );
}

FaceScanStatus.propTypes = {
  isFloating: PropTypes.bool,
  isOffer: PropTypes.bool,
};

export default FaceScanStatus;
