import PropTypes from 'prop-types';

const wholePercent = 100;

function FaceCrop({ url, frame, label = '' }) {
  return (
    <span className="face-crop">
      <img
        src={url}
        alt={label}
        loading="lazy"
        draggable="false"
        style={{
          width: `${wholePercent / frame.width}%`,
          height: `${wholePercent / frame.height}%`,
          left: `${(-frame.x / frame.width) * wholePercent}%`,
          top: `${(-frame.y / frame.height) * wholePercent}%`,
        }}
      />
    </span>
  );
}

FaceCrop.propTypes = {
  url: PropTypes.string,
  frame: PropTypes.shape({
    x: PropTypes.number.isRequired,
    y: PropTypes.number.isRequired,
    width: PropTypes.number.isRequired,
    height: PropTypes.number.isRequired,
  }).isRequired,
  label: PropTypes.string,
};

export default FaceCrop;
