import PropTypes from 'prop-types';

const paths = {
  back: 'M19 12H5M11 6l-6 6 6 6',
  camera: 'M4 8h4l2-3h4l2 3h4v11H4zM12 16a3 3 0 1 0 0-6 3 3 0 0 0 0 6z',
  check: 'M5 12l5 5 9-10',
  close: 'M6 6l12 12M18 6L6 18',
  comment: 'M4 5h16v11H10l-6 4z',
  edit: 'M4 20h4L19 9l-4-4L4 16zM13 7l4 4',
  expand: 'M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5',
  external: 'M14 4h6v6M20 4l-9 9M18 14v6H4V6h6',
  flip: 'M12 3v18M9 6H4v12h5M15 6h5v12h-5',
  folder: 'M3 6h6l2 2h10v11H3z',
  like: 'M12 20C5 15 3 12 3 8.5a4.5 4.5 0 0 1 9-1 4.5 4.5 0 0 1 9 1c0 3.5-2 6.5-9 11.5z',
  merge: 'M6 4v3c0 5 6 4 6 9v4M18 4v3c0 5-6 4-6 9M9 17l3 3 3-3',
  next: 'M9 5l7 7-7 7',
  panel: 'M4 5h16v14H4zM15 5v14',
  person: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM5 20c1-4 4-5 7-5s6 1 7 5',
  previous: 'M15 5l-7 7 7 7',
  share: 'M13 5l7 6-7 6v-4c-5 0-8 2-9 5 0-6 4-9 9-9z',
  search: 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM16 16l5 5',
};

function Icon({ name }) {
  return (
    <svg className="icon" viewBox="0 0 24 24" aria-hidden="true">
      <path d={paths[name]} />
    </svg>
  );
}

Icon.propTypes = {
  name: PropTypes.oneOf(Object.keys(paths)).isRequired,
};

export default Icon;
