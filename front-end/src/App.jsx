import { useState, useEffect, useRef, useMemo, useCallback } from 'react'
import './App.css'
import Tree from 'react-d3-tree';
import PropTypes from 'prop-types';
import axiosConfig from './axiosConfig';
import FamilyDocumentsModal from './FamilyDocumentsModal';
import FamilyTreeSelect from './FamilyTreeSelect';
import { searchFamilies, useRemoteSearch } from './useRemoteSearch';
import Icon from './Icon';
import PersonAvatar, { PersonAvatars } from './PersonAvatar';
import { initialsOf, personName } from './avatarInitials';
import ThemeToggle from './ThemeToggle';
import PersonDateField from './PersonDateField';
import PersonNameTokens from './PersonNameTokens';
import PersonRelativeSuggestions from './PersonRelativeSuggestions';
import PersonPhotos from './PersonPhotos';
import BaptismFields from './BaptismFields';
import { baptismPayload, emptyBaptismForm } from './baptism';
import NewPersonModal from './NewPersonModal';
import GedcomImportModal from './GedcomImportModal';
import AvatarCropModal from './AvatarCropModal';
import ActivityFeedPage from './ActivityFeedPage';
import PersonHistory from './PersonHistory';
import DescendantSearchModal from './DescendantSearchModal';
import GlobalSearch from './GlobalSearch';
import GrandchildParentModal from './GrandchildParentModal';
import PhotoSearchModal from './PhotoSearchModal';
import LoosePhotosModal from './LoosePhotosModal';
import PendingInstagramPeople from './PendingInstagramPeople';
import FaceComparisonModal from './FaceComparisonModal';
import ProfileLinkField from './ProfileLinkField';
import PersonDetailsList from './PersonDetailsList';
import TreeCandle from './TreeCandle';
import { reportTreeView } from './candleMotion';
import { useThemePreference } from './useThemePreference';
import { useDismissOnOutsideClick } from './useDismissOnOutsideClick';
import { useSidebarResize } from './useSidebarResize';
import { familyOfNode } from './documentOwners';
import {
  documentsPagePath,
  familyLinkFrom,
  personLinkFrom,
  personPagePath,
  personTreePath,
  readSelectedFamilyId,
  writeSelectedFamilyId,
} from './familyTreeSelection';
import {
  buildPartnerPayload,
  buildRelationCouplePayload,
  buildPersonPayload,
  buildRelativePayload,
  buildAuthorshipPayload,
  buildContactPayload,
  buildReplacementPayload,
  findPersonNode,
  formatPersonDate,
  isDeceased,
  formatTreePersonName,
  grandchildRelationships,
  inheritedLastName,
  isAncestorRelationship,
  isDeletedCouple,
  isEmptyCouple,
  isWomanRelationship,
  normalizePersonDate,
  parentChoiceKey,
  parentChoices,
  personFormFrom,
  personActions,
} from './relativeActions';
import { personPageHint, personPageShortcut } from './personPageShortcut';
import { deleteAvatar, saveAvatar } from './personRequests';
import { treeCanvasBackgroundPosition } from './treeCanvasStyle';
import { cascadeCards, grandparentX, groupSpouses, linkSourceX, slotX, spouseSlots } from './spouseGroups';
const axios = axiosConfig;

const emptyPersonForm = {
  firstName: '',
  lastName: '',
  thirdName: '',
  maidenName: '',
  gender: '',
  birthDate: '',
  endDate: '',
  adopted: false,
  deceased: false,
  city: '',
  birthPlace: '',
  phone: '',
  instagramUrls: '',
  facebookUrls: '',
  odnoklassnikiUrls: '',
  telegramUrl: '',
  createdById: '',
  editedById: '',
  ...emptyBaptismForm,
};

const emptyEditorPartner = { firstName: '', lastName: '', maidenName: '' };

const sidebarAvatarSize = 72;
const existingFamilyLimit = 8;
const ancestorMarkerGap = 31;
const ancestorMarkerHeight = 26;
const ancestorMarkerRadius = 5;
const ancestorMarkerFontSize = 8;
const horizontalCenter = 0.5;
const singleAncestorCount = 1;
const centeredLinkOffset = 0;
const individualBranchBend = 0.65;
const parentMarkerWidth = 120;
const parentMarkerHeight = 40;
const parentMarkerTop = -17;
const parentMarkerRadius = 9;
const parentMarkerLabelY = -1;
const parentMarkerActionY = 14;
const parentMarkerLabelText = 11;
const keyboardTabIndex = 0;
const nextGeneration = 1;

const emptyPairForm = {
  manFirstName: '',
  manLastName: '',
  womanFirstName: '',
  womanLastName: '',
  womanMaidenName: '',
};

// Relatives whose parents the user picks explicitly (T4 of docs/epics/multiple-spouses.md).
const childRelationships = ['son', 'daughter'];
const siblingRelationships = ['brother', 'sister'];

// The relationship of the selected card's couple, editable only when the card is a pair.
const coupleFormFrom = (attributes, role) => (
  attributes?.man?.person_id && attributes?.woman?.person_id
    ? {
      startDate: formatPersonDate(attributes.start_date || ''),
      endDate: formatPersonDate(attributes.end_date || ''),
      position: attributes[`${role}_position`] ?? '',
    }
    : null
);

const relativeLabels = {
  father: 'father',
  mother: 'mother',
  brother: 'brother',
  sister: 'sister',
  son: 'son',
  daughter: 'daughter',
  granddaughter: 'granddaughter',
  grandson: 'grandson',
  male_ancestor: 'male ancestor',
  female_ancestor: 'female ancestor',
  partner: 'partner',
};

function App({ onSignOut }) {
  const { preference: themePreference, choosePreference: chooseTheme } = useThemePreference();
  const [translate, setTranslate] = useState({ x: 700, y: 100 });
  const [data, setData] = useState([]);
  const [families, setFamilies] = useState([]);
  const [selectedFamilyId, setSelectedFamilyId] = useState(
    () => familyLinkFrom(window.location.search) || readSelectedFamilyId(window.localStorage),
  );
  const [isLoadingFamilies, setIsLoadingFamilies] = useState(false);
  const [isLoadingTree, setIsLoadingTree] = useState(false);
  const [loadedRootIds, setLoadedRootIds] = useState(new Set());
  const [selectedNode, setSelectedNode] = useState(null);
  const [selectedPersonRole, setSelectedPersonRole] = useState(null);
  const [isRelationModalOpen, setIsRelationModalOpen] = useState(false);
  const [relationshipType, setRelationshipType] = useState('child');
  const [relationshipTargetId, setRelationshipTargetId] = useState('');
  const [relationError, setRelationError] = useState('');
  const [isCreatingNewRelation, setIsCreatingNewRelation] = useState(false);
  const [parentRole, setParentRole] = useState('man');
  const [newManName, setNewManName] = useState('');
  const [newWomanName, setNewWomanName] = useState('');
  const [newWomanMaidenName, setNewWomanMaidenName] = useState('');
  const [isUploading, setIsUploading] = useState(false);
  const [dualParentLoadingId, setDualParentLoadingId] = useState(null);
  const [isMenuOpen, setIsMenuOpen] = useState(false);
  const [isSidebarOpen, setIsSidebarOpen] = useState(true);
  const [isImportModalOpen, setIsImportModalOpen] = useState(false);
  const [isNewPersonModalOpen, setIsNewPersonModalOpen] = useState(false);
  const [searchAncestor, setSearchAncestor] = useState(null);
  const [pendingLink, setPendingLink] = useState(null);
  const [isPhotoSearchOpen, setIsPhotoSearchOpen] = useState(false);
  const [isPhotoUploadOpen, setIsPhotoUploadOpen] = useState(false);
  const [documentsFamily, setDocumentsFamily] = useState(null);
  const [isPendingInstagramReviewOpen, setIsPendingInstagramReviewOpen] = useState(false);
  const [isFaceComparisonOpen, setIsFaceComparisonOpen] = useState(false);
  const [isActivityFeedOpen, setIsActivityFeedOpen] = useState(false);
  const [copiedPersonId, setCopiedPersonId] = useState(null);
  // The photo waiting to be cropped, and whose avatar it becomes.
  const [cropRequest, setCropRequest] = useState(null);
  const [isPhotoDragActive, setIsPhotoDragActive] = useState(false);
  const [treeZoom, setTreeZoom] = useState(1);
  const [personAction, setPersonAction] = useState(null);
  const isAddingAncestor = isAncestorRelationship(personAction?.relationship);
  const isAddingGrandchild = grandchildRelationships.includes(personAction?.relationship);
  const [isPersonEditorOpen, setIsPersonEditorOpen] = useState(false);
  const [isAddingEditorPartner, setIsAddingEditorPartner] = useState(false);
  const [editorPartner, setEditorPartner] = useState(emptyEditorPartner);
  const [editorChoices, setEditorChoices] = useState(null);
  const [existingParentSearch, setExistingParentSearch] = useState('');
  const [selectedExistingParentId, setSelectedExistingParentId] = useState('');
  const [personForm, setPersonForm] = useState(emptyPersonForm);
  const [pairForm, setPairForm] = useState(emptyPairForm);
  const [personActionError, setPersonActionError] = useState('');
  const [isSavingPersonAction, setIsSavingPersonAction] = useState(false);
  const [parentOptions, setParentOptions] = useState(null);
  const [parentKey, setParentKey] = useState('');
  const [initialParentKey, setInitialParentKey] = useState('');
  const [coupleForm, setCoupleForm] = useState(null);
  const [adminUsers, setAdminUsers] = useState([]);
  const [partnerSearch, setPartnerSearch] = useState('');
  const [existingPartner, setExistingPartner] = useState(null);
  const parentRequestRef = useRef(0);
  const treeContainer = useRef(null);
  const clickTimeoutRef = useRef(null);
  const lastClickedNodeRef = useRef(null);
  const menuRef = useRef(null);
  const settingsButtonRef = useRef(null);
  const treePageRef = useRef(null);
  const personActionModalRef = useRef(null);
  const personEditorRef = useRef(null);
  const relationModalRef = useRef(null);

  const closeMenu = useCallback(() => setIsMenuOpen(false), []);

  const toggleSidebar = () => {
    setIsSidebarOpen((open) => !open);
  };

  const {
    width: sidebarWidth,
    isResizing: isSidebarResizing,
    startResize: handleSidebarResizeStart,
  } = useSidebarResize(treePageRef, isSidebarOpen);

  const centerTree = () => {
    if (!treeContainer.current) {
      return;
    }

    const dimensions = treeContainer.current.getBoundingClientRect();
    setTranslate({
      x: dimensions.width / 2,
      y: dimensions.height / 4,
    });
  };


  useEffect(() => {
    centerTree();
  }, [data]);

  const fetchFamilies = async () => {
    setIsLoadingFamilies(true);
    try {
      const response = await axios.get('/api/couples');
      setFamilies(response.data);
      return response.data;
    } catch (error) {
      setFamilies([]);
      return null;
    } finally {
      setIsLoadingFamilies(false);
    }
  };

  const handlePeopleImported = () => fetchFamilies();

  useEffect(() => {
    axios.get('/api/admin_users')
      .then((response) => setAdminUsers(response.data))
      .catch(() => setAdminUsers([]));
  }, []);

  useEffect(() => {
    const restoreSelectedFamily = async () => {
      const loadedFamilies = await fetchFamilies();
      const personLink = personLinkFrom(window.location.search);
      if (personLink || familyLinkFrom(window.location.search)) {
        window.history.replaceState(null, '', window.location.pathname);
      }
      if (personLink) {
        try {
          await handleOpenPersonTree(personLink.personId, { edit: personLink.edit });
          return;
        } catch {
          window.alert('Could not open the person from the link.');
        }
      }
      const storedFamilyId = readSelectedFamilyId(window.localStorage);
      if (!loadedFamilies || !storedFamilyId) {
        return;
      }
      if (!loadedFamilies.some((family) => family.id === storedFamilyId)) {
        setSelectedFamilyId('');
        return;
      }
      await fetchTree(storedFamilyId);
    };

    restoreSelectedFamily();
    // Runs once on load: the link and the stored family only matter when the app opens.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    writeSelectedFamilyId(window.localStorage, selectedFamilyId);
  }, [selectedFamilyId]);

  useDismissOnOutsideClick(isMenuOpen, menuRef, closeMenu);

  // The couples drawn at the top: the root, or every couple under the unseen partners node.
  const treeRootIds = (tree) => (tree.attributes?.partners ? tree.children.map((child) => child.id) : [tree.id]);

  const fetchTree = async (familyId, { append = false } = {}) => {
    if (!familyId) {
      return null;
    }
    setIsLoadingTree(true);
    try {
      const response = await axios.get(`/api/couples/${familyId}`);
      if (append) {
        setData((previous) => [...previous, response.data]);
        setLoadedRootIds((previous) => new Set([...previous, ...treeRootIds(response.data)]));
      } else {
        setData([response.data]);
        setLoadedRootIds(new Set(treeRootIds(response.data)));
      }
      return response.data;
    } catch (error) {
      setData([]);
      return null;
    } finally {
      setIsLoadingTree(false);
    }
  };

  const openPersonEditor = (nodeDatum, role) => {
    const person = nodeDatum.attributes[role];
    setPersonForm({ ...personFormFrom(person), gender: person.gender || '' });
    setIsAddingEditorPartner(false);
    setEditorPartner(emptyEditorPartner);
    setPersonActionError('');
    setEditorChoices(null);
    setCoupleForm(coupleFormFrom(nodeDatum.attributes, role));
    loadParentOptions(person.person_id, role, 'self');
    setIsPersonEditorOpen(true);
  };

  const handleNodeClick = (nodeDatum, toggleNode, role = null) => {
    setSelectedPersonRole(role ?? getPrimaryPersonRole(nodeDatum));
    if (clickTimeoutRef.current && lastClickedNodeRef.current?.id === nodeDatum.id && lastClickedNodeRef.current?.role === role) {
      clearTimeout(clickTimeoutRef.current);
      clickTimeoutRef.current = null;
      lastClickedNodeRef.current = null;
      setSelectedNode(nodeDatum);
      const person = nodeDatum.attributes?.[role];
      if (role && person && !person.deleted) {
        openPersonEditor(nodeDatum, role);
      } else {
        setIsRelationModalOpen(true);
        setRelationshipType('child');
        setRelationshipTargetId('');
        setRelationError('');
        setIsCreatingNewRelation(false);
        setParentRole('man');
        setNewManName('');
        setNewWomanName('');
      }
      return;
    }

    if (clickTimeoutRef.current) {
      clearTimeout(clickTimeoutRef.current);
    }
    lastClickedNodeRef.current = { id: nodeDatum.id, role };
    clickTimeoutRef.current = setTimeout(() => {
      setSelectedNode(nodeDatum);
      toggleNode();
      clickTimeoutRef.current = null;
      lastClickedNodeRef.current = null;
    }, 250);
  };

  const reloadTree = () => fetchTree(selectedFamilyId);

  const uploadAvatar = async (role, file) => {
    const personId = selectedNode?.attributes?.[role]?.person_id;
    if (!personId || !file) {
      return;
    }

    try {
      setIsUploading(true);
      setPersonActionError('');
      await saveAvatar(personId, file);
      await reloadTree();
    } catch (error) {
      setPersonActionError(error.response?.data?.error || 'Unable to save the photo.');
    } finally {
      setIsUploading(false);
    }
  };

  const closeCropModal = () => setCropRequest(null);

  const closeImportModal = () => setIsImportModalOpen(false);

  const openImportModal = () => {
    setIsImportModalOpen(true);
    setIsMenuOpen(false);
  };

  const openNewPersonModal = () => {
    setIsNewPersonModalOpen(true);
    setIsMenuOpen(false);
  };

  const closeNewPersonModal = () => setIsNewPersonModalOpen(false);

  const openPhotoSearch = () => {
    setIsPhotoSearchOpen(true);
    setIsMenuOpen(false);
  };

  const closePhotoSearch = () => setIsPhotoSearchOpen(false);

  const openPhotoUpload = () => {
    setIsMenuOpen(false);
    setIsPhotoUploadOpen(true);
  };

  const closePhotoUpload = () => {
    setIsPhotoUploadOpen(false);
    settingsButtonRef.current?.focus();
  };

  const openPendingInstagramReview = () => {
    setIsMenuOpen(false);
    setIsPendingInstagramReviewOpen(true);
  };

  const closePendingInstagramReview = () => {
    setIsPendingInstagramReviewOpen(false);
    settingsButtonRef.current?.focus();
  };

  const openFaceComparison = () => {
    setIsFaceComparisonOpen(true);
    setIsMenuOpen(false);
  };

  const closeFaceComparison = () => setIsFaceComparisonOpen(false);

  const openActivityFeed = () => {
    setIsActivityFeedOpen(true);
    setIsMenuOpen(false);
  };

  const closeActivityFeed = () => setIsActivityFeedOpen(false);

  const openPersonInTree = async (personId) => {
    try {
      await handleOpenPersonTree(personId);
      setIsActivityFeedOpen(false);
    } catch (error) {
      window.alert(error.message || 'Could not open this person in the tree.');
    }
  };

  const handleOpenPersonTree = async (personId, { edit = false } = {}) => {
    const { data: person } = await axios.get(`/api/people/${personId}`);
    const coupleId = person.couples[0]?.id;
    if (!coupleId) {
      throw new Error('This person has no family tree yet.');
    }
    setIsPhotoSearchOpen(false);
    const match = findPersonNode(await handleFamilySelect(coupleId), personId);
    if (!match) {
      return;
    }
    setSelectedPersonRole(match.role);
    setSelectedNode(match.node);
    if (edit) {
      openPersonEditor(match.node, match.role);
    }
    return match;
  };

  const handleOpenDescendant = async (personId) => {
    const match = data.map((root) => findPersonNode(root, personId)).find(Boolean);
    if (match) {
      setSelectedPersonRole(match.role);
      setSelectedNode(match.node);
    } else if (!(await handleOpenPersonTree(personId))) {
      throw new Error('Could not open this person in the tree.');
    }
  };

  const handlePersonCreated = async (coupleId) => {
    setIsNewPersonModalOpen(false);
    await fetchFamilies();
    if (coupleId) {
      await handleFamilySelect(coupleId);
    }
  };

  const handleGedcomExport = async () => {
    if (!selectedFamilyId) {
      return;
    }
    setIsMenuOpen(false);
    let response;
    try {
      response = await axios.get(`/api/gedcom/export/${selectedFamilyId}`, { responseType: 'blob' });
    } catch {
      window.alert('Could not export this family tree. Try again.');
      return;
    }
    const blob = new Blob([response.data], { type: 'text/plain' });
    const downloadUrl = window.URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = downloadUrl;
    link.download = `family-${selectedFamilyId}.ged`;
    document.body.appendChild(link);
    link.click();
    link.remove();
    window.URL.revokeObjectURL(downloadUrl);
  };

  const handleGedcomImported = async (rootId) => {
    closeImportModal();
    await fetchFamilies();
    if (rootId) {
      await handleFamilySelect(rootId);
    }
  };

  const copyPersonId = async () => {
    try {
      await navigator.clipboard.writeText(selectedPerson.person_id);
      setCopiedPersonId(selectedPerson.person_id);
    } catch {
      // The clipboard needs HTTPS or a user gesture; show the id so it can be copied by hand.
      window.prompt('Copy the UUID:', selectedPerson.person_id);
    }
  };

  const openCropModal = (role, file) => {
    if (file) {
      setCropRequest({ role, file });
    }
  };

  const handleAvatarFileSelect = (event) => {
    const file = event.target.files?.[0];
    if (!file) {
      return;
    }
    openCropModal(activePersonRole, file);
    event.target.value = '';
  };

  const handleAvatarPaste = (event) => {
    const file = [...event.clipboardData.files].find(({ type }) => type.startsWith('image/'));
    if (!file || isUploading) {
      return;
    }
    event.preventDefault();
    openCropModal(activePersonRole, file);
  };

  const handleCropSave = async (croppedFile) => {
    const { role } = cropRequest;
    closeCropModal();
    await uploadAvatar(role, croppedFile);
  };

  const adoptedCardDash = '6 4';
  const candleInset = 10;
  const candleFooting = 4;
  const personWidth = 90;
  const personHeight = 60;
  const personY = -22;
  const avatarSize = 26;
  const avatarPadding = 4;
  const treeInitialsFontSize = 10;

  const formatPersonName = (person) => {
    if (!person) {
      return '';
    }
    const first = person.first_name?.trim() || '';
    return `${first}`.trim();
  };

  const formatBirthDate = (person) => {
    if (!person?.birth_date) {
      return '';
    }
    return String(person.birth_date).trim().split('-')[0];
  };

  const getPrimaryPersonRole = (node) => {
    if (!node?.attributes) {
      return null;
    }

    if (node.attributes.man?.native) {
      return 'man';
    }

    if (node.attributes.woman?.native) {
      return 'woman';
    }

    if (node.attributes.man) {
      return 'man';
    }

    if (node.attributes.woman) {
      return 'woman';
    }

    return null;
  };

  const renderDeletedPerson = (xOffset, onClick, onReplace) => (
    <g>
      <rect
        width={personWidth}
        height={personHeight}
        y={personY}
        x={xOffset}
        onClick={onClick}
        className="tree-placeholder-box"
        strokeWidth="2"
        strokeDasharray="5 4"
        rx="10"
        ry="10"
        opacity="0.55"
      />
      <text
        className="tree-placeholder-label"
        x={xOffset + 10}
        y={personY + 34}
        fontSize="11"
        fontWeight="600"
        onClick={onClick}
      >
        Deleted
      </text>
      <g
        transform={`translate(${xOffset + personWidth - 14},${personY + personHeight - 14})`}
        onClick={(event) => {
          event.stopPropagation();
          onReplace();
        }}
        style={{ cursor: 'pointer' }}
      >
        <circle r="11" className="tree-add-badge" />
        <text className="tree-add-badge-glyph" x="-5" y="5" fontSize="16" fontWeight="700" pointerEvents="none">
          +
        </text>
      </g>
    </g>
  );

  const renderPossibleAncestorMarker = (person, xOffset) => {
    const ancestors = person.possible_ancestors;
    if (!ancestors?.length) return null;

    const center = xOffset + personWidth * horizontalCenter;
    const bottom = personY - ancestorMarkerGap;
    const top = bottom - ancestorMarkerHeight;
    const names = ancestors.map((ancestor) => ancestor.name).join(', ');
    const [firstAncestor] = ancestors;
    const caption = ancestors.length === singleAncestorCount
      ? formatTreePersonName(firstAncestor.name)
      : `${ancestors.length} people`;

    return (
      <a
        className="tree-ancestor-marker"
        href={`?person=${person.person_id}&edit=1`}
        aria-label={`Possible ancestors of ${personName(person)}: ${names}`}
      >
        <title>{`Possible ancestors: ${names}. Exact relationship unknown.`}</title>
        <path d={`M${center},${bottom} V${personY}`} />
        <rect x={xOffset} y={top} width={personWidth} height={ancestorMarkerHeight} rx={ancestorMarkerRadius} />
        <text x={center} y={top + ancestorMarkerFontSize} textAnchor="middle" fontSize={ancestorMarkerFontSize}>
          Possible ancestry
        </text>
        <text x={center} y={bottom - ancestorMarkerRadius} textAnchor="middle" fontSize={ancestorMarkerFontSize}>
          {caption}
        </text>
      </a>
    );
  };

  const renderPerson = (person, xOffset, onClick, role, onReplace, showPossibleAncestors = true) => {
    if (person.deleted) {
      return renderDeletedPerson(xOffset, onClick, onReplace);
    }

    const textX = xOffset + avatarSize + avatarPadding * 2;
    const avatarX = xOffset + avatarPadding;
    const clipId = `avatar-clip-${person?.id ?? role}-${xOffset}`;
    const borderColor = role === 'woman' ? 'rgb(252, 129, 129)' : 'rgb(23, 180, 206)';
    const fullName = formatPersonName(person) || 'Unknown';
    const name = formatTreePersonName(fullName, true);
    const lastName = person?.last_name?.trim() || '';
    const birthDate = formatBirthDate(person);

    return (
      <g data-person-id={person.person_id}>
        <title>{`${person.adopted ? `${fullName} (adopted)` : fullName}\n${personPageHint}`}</title>
        {showPossibleAncestors && renderPossibleAncestorMarker(person, xOffset)}
        <defs>
          <clipPath id={clipId}>
            <circle
              cx={avatarX + avatarSize / 2}
              cy={personY + avatarPadding + avatarSize / 2}
              r={avatarSize / 2}
            />
          </clipPath>
        </defs>
        <rect
          width={personWidth}
          height={personHeight}
          y={personY}
          x={xOffset}
          onClick={onClick}
          className="tree-person-card"
          stroke={borderColor}
          strokeWidth="2"
          strokeDasharray={person.adopted ? adoptedCardDash : undefined}
          rx="10"
          ry="10"
        />
        {person.avatar_url ? (
          <image
            href={person.avatar_url}
            x={avatarX}
            y={personY + avatarPadding}
            width={avatarSize}
            height={avatarSize}
            clipPath={`url(#${clipId})`}
            onClick={onClick}
          />
        ) : (
          <g className="tree-person-avatar-placeholder" onClick={onClick}>
            <circle
              cx={avatarX + avatarSize / 2}
              cy={personY + avatarPadding + avatarSize / 2}
              r={avatarSize / 2}
            />
            <text
              x={avatarX + avatarSize / 2}
              y={personY + avatarPadding + avatarSize / 2}
              textAnchor="middle"
              dominantBaseline="central"
              fontSize={treeInitialsFontSize}
              strokeWidth="0"
            >
              {initialsOf(personName(person))}
            </text>
          </g>
        )}
        <text
          className="tree-person-name"
          x={textX}
          y={personY + 28}
          strokeWidth="0"
          fontSize="13"
          fontWeight="600"
          onClick={onClick}
        >
          {name}
        </text>
        {lastName && (
          <text
            className="tree-person-meta"
            x={textX}
            y={personY + 37}
            strokeWidth="0"
            fontSize="8"
            onClick={onClick}
          >
            {lastName}
          </text>
        )}
        {birthDate && (
          <text
            className="tree-person-meta"
            x={textX}
            y={personY + 48}
            strokeWidth="0"
            fontSize="8"
            onClick={onClick}
          >
            {birthDate}
          </text>
        )}
        {isDeceased(person) && (
          <TreeCandle x={xOffset + personWidth - candleInset} y={personY + candleFooting} personId={person.person_id} />
        )}
      </g>
    );
  };

  const renderCouplePlaceholder = (label, onClick, onReplace) => (
    <g>
      <rect
        width="150"
        height={personHeight}
        y={personY}
        x="-75"
        onClick={onClick}
        className="tree-placeholder-box"
        strokeWidth="2"
        strokeDasharray="6 5"
        rx="12"
        ry="12"
        opacity="0.5"
      />
      <text
        className="tree-placeholder-label"
        x="-16"
        y="13"
        fontSize="11"
        fontWeight="600"
        textAnchor="middle"
        onClick={onClick}
      >
        {label}
      </text>
      <g
        transform="translate(57,8)"
        onClick={(event) => {
          event.stopPropagation();
          onReplace();
        }}
        style={{ cursor: 'pointer' }}
      >
        <circle r="14" className="tree-add-badge" />
        <text className="tree-add-badge-glyph" x="-6" y="6" fontSize="20" fontWeight="700" pointerEvents="none">
          +
        </text>
      </g>
    </g>
  );

  const handleLoadParentTree = async (parentId, event, nodeId) => {
    event?.stopPropagation();
    if (!parentId || loadedRootIds.has(parentId)) {
      return;
    }

    setDualParentLoadingId(nodeId);
    setSelectedFamilyId(parentId);
    try {
      await fetchTree(parentId);
    } finally {
      setDualParentLoadingId(null);
    }
  };

  const renderParentToggle = (parentId, x, role, nodeId, y = -36) => {
    const isDisabled = dualParentLoadingId === nodeId;
    return (
      <g
        transform={`translate(${x},${y})`}
        onClick={(event) => handleLoadParentTree(parentId, event, nodeId)}
        style={{ cursor: isDisabled ? 'not-allowed' : 'pointer' }}
      >
        <circle r="12" fill={isDisabled ? '#94a3b8' : role === 'woman' ? '#f97316' : '#0ea5e9'} />
        <text fill="white" x="-6" y="5" fontSize="14" fontWeight="bold" pointerEvents="none">
          ⇄
        </text>
      </g>
    );
  };

  const spouseTooltip = (person, couple) => [
    formatPersonName(person) || 'Unknown',
    [person.birth_date, person.end_date].some(Boolean)
      && `Life: ${formatPersonDate(person.birth_date || '') || '?'} – ${formatPersonDate(person.end_date || '') || '?'}`,
    [couple.attributes.start_date, couple.attributes.end_date].some(Boolean)
      && `Married: ${formatPersonDate(couple.attributes.start_date || '') || '?'} – ${formatPersonDate(couple.attributes.end_date || '') || '?'}`,
    'Double-click to edit',
    personPageHint,
  ].filter(Boolean).join('\n');

  // Deeper in the tree: the last couple in front, earlier partners stacked behind the last partner,
  // each a little further right, up and darker.
  const renderSpouseCascade = (spouses, toggleNode) => {
    const { native, front, behind } = cascadeCards(spouses);
    const frontX = front.role === 'man' ? -92 : 2;
    const nodeOffsetX = native.role === 'man' ? 44 : -44;
    const visible = [native, front];
    const behindParentId = ({ couple, role }) => {
      const parentId = couple.attributes[`${role}_parent_id`];
      return parentId && !loadedRootIds.has(parentId) ? parentId : null;
    };
    return (
      <g transform={`translate(${nodeOffsetX},0)`}>
        {behind.map((partner, index) => ({ partner, depth: index + 1 })).reverse().map(({ partner, depth }) => {
          const onClick = () => handleNodeClick(partner.couple, toggleNode, partner.role);
          return (
            <g key={partner.couple.id} transform={`translate(${depth * 10},${depth * -8})`}>
              <title>{spouseTooltip(partner.person, partner.couple)}</title>
              {renderPerson(partner.person, frontX, onClick, partner.role,
                () => openPersonReplacement(partner.couple, partner.role), false)}
              <rect
                data-person-id={partner.person.deleted ? undefined : partner.person.person_id}
                className="tree-spouse-shade"
                width={personWidth}
                height={personHeight}
                x={frontX}
                y={personY}
                rx="10"
                ry="10"
                opacity={Math.min(0.15 * depth, 0.6)}
                onClick={onClick}
              />
              {/* ponytail: on the card's peeking top-right corner; many stacked toggles overlap. */}
              {behindParentId(partner) && renderParentToggle(behindParentId(partner), frontX + personWidth, partner.role,
                partner.couple.id, personY)}
            </g>
          );
        })}
        {visible.map(({ role, person, couple }) => {
          const x = role === 'man' ? -92 : 2;
          const parentId = couple.attributes[`${role}_parent_id`];
          return (
            <g key={`${couple.id}-${role}`}>
              {renderPerson(person, x, () => handleNodeClick(couple, toggleNode, role), role,
                () => openPersonReplacement(couple, role))}
              {parentId && !loadedRootIds.has(parentId) && renderParentToggle(parentId, x + 14, role, couple.id)}
            </g>
          );
        })}
      </g>
    );
  };

  // One person with several couples: each card acts as that person in its own couple.
  const renderSpouseGroup = (nodeDatum, toggleNode) => {
    if (nodeDatum.attributes.spouses.cascade) {
      return renderSpouseCascade(nodeDatum.attributes.spouses, toggleNode);
    }
    const slots = spouseSlots(nodeDatum.attributes.spouses);
    return (
      <g>
        {slots.map(({ role, person, couple }, index) => {
          const x = slotX(index, slots.length);
          const parentId = couple.attributes[`${role}_parent_id`];
          return (
            <g key={`${couple.id}-${role}`}>
              {renderPerson(person, x, () => handleNodeClick(couple, toggleNode, role), role,
                () => openPersonReplacement(couple, role))}
              {parentId && !loadedRootIds.has(parentId) && renderParentToggle(parentId, x + 14, role, couple.id)}
            </g>
          );
        })}
      </g>
    );
  };

  const renderRectSvgNode = ({ nodeDatum, toggleNode }) => {
    const link = nodeDatum.attributes?.unknown_parent;
    if (link) {
      return (
        <g
          className="tree-unknown-parent"
          role="button"
          tabIndex={keyboardTabIndex}
          aria-label={`Choose parent of ${link.grandchild_name} among the children of ${link.grandparent_name}`}
          onClick={() => setPendingLink(link)}
          onKeyDown={(event) => {
            if (event.key === 'Enter' || event.key === ' ') {
              event.preventDefault();
              setPendingLink(link);
            }
          }}
        >
          <title>{`Grandchild of ${link.grandparent_name} · ${link.grandchild_name}`}</title>
          <rect x={-parentMarkerWidth * horizontalCenter} y={parentMarkerTop}
            width={parentMarkerWidth} height={parentMarkerHeight} rx={parentMarkerRadius} />
          <text textAnchor="middle" y={parentMarkerLabelY} fontSize={parentMarkerLabelText}>Parent unknown</text>
          <text textAnchor="middle" y={parentMarkerActionY} fontSize={parentMarkerLabelText} fontWeight="bold">Choose parent</text>
        </g>
      );
    }
    // The server groups a root person's couples under this unseen node.
    if (nodeDatum.attributes?.partners) {
      return <g />;
    }
    if (nodeDatum.attributes?.spouses) {
      return renderSpouseGroup(nodeDatum, toggleNode);
    }
    const onNodeClick = () => handleNodeClick(nodeDatum, toggleNode);
    const onManClick = () => handleNodeClick(nodeDatum, toggleNode, 'man');
    const onWomanClick = () => handleNodeClick(nodeDatum, toggleNode, 'woman');
    const attributes = nodeDatum.attributes || {};
    const manParentId = attributes.man_parent_id;
    const womanParentId = attributes.woman_parent_id;
    const showManToggle = Boolean(manParentId && !loadedRootIds.has(manParentId));
    const showWomanToggle = Boolean(womanParentId && !loadedRootIds.has(womanParentId));
    const hasMan = Boolean(attributes?.man);
    const hasWoman = Boolean(attributes?.woman);
    const hasDualParents = hasMan && hasWoman;
    const manIsNative = Boolean(attributes?.man?.native);
    const womanIsNative = Boolean(attributes?.woman?.native);
    const nodeOffsetX = hasDualParents ? (manIsNative ? 44 : womanIsNative ? -44 : 0) : 0;
    const deletedCouple = isDeletedCouple(attributes);
    const emptyCouple = isEmptyCouple(attributes);

    return (
      <g>
        {deletedCouple ? (
          renderCouplePlaceholder('Couple deleted', onNodeClick, () => openPersonReplacement(nodeDatum))
        ) : emptyCouple ? (
          renderCouplePlaceholder('Parents not added', onNodeClick, () => openPersonReplacement(nodeDatum))
        ) : hasDualParents && manIsNative ? (
          <g transform={`translate(${nodeOffsetX},0)`} >
            {renderPerson(nodeDatum.attributes.man, -92, onManClick, 'man', () => openPersonReplacement(nodeDatum, 'man'))}
            {renderPerson(nodeDatum.attributes.woman, 2, onWomanClick, 'woman', () => openPersonReplacement(nodeDatum, 'woman'))}
          </g>

        ) : hasDualParents && womanIsNative ? (
          <g transform={`translate(${nodeOffsetX},0)`} >
            {renderPerson(nodeDatum.attributes.man, -92, onManClick, 'man', () => openPersonReplacement(nodeDatum, 'man'))}
            {renderPerson(nodeDatum.attributes.woman, 2, onWomanClick, 'woman', () => openPersonReplacement(nodeDatum, 'woman'))}
          </g>
        ) : hasDualParents ? (
          <g transform={`translate(${nodeOffsetX},0)`} >
            {renderPerson(nodeDatum.attributes.man, -92, onManClick, 'man', () => openPersonReplacement(nodeDatum, 'man'))}
            {renderPerson(nodeDatum.attributes.woman, 2, onWomanClick, 'woman', () => openPersonReplacement(nodeDatum, 'woman'))}
          </g>
        ) : hasMan ? (
          <g transform="matrix(1,0,0,1,0,0)" >
            {renderPerson(nodeDatum.attributes.man, -44, onManClick, 'man', () => openPersonReplacement(nodeDatum, 'man'))}
          </g>
        ) : hasWoman ? (
          <g transform="matrix(1,0,0,1,0,0)" >
            {renderPerson(nodeDatum.attributes.woman, -44, onWomanClick, 'woman', () => openPersonReplacement(nodeDatum, 'woman'))}
          </g>
        ) : (
          <g transform="matrix(1,0,0,1,0,0)" >
            <rect width={personWidth} opacity="1" height={personHeight} y={personY} x="-44" onClick={onNodeClick} strokeWidth="0" fill='red' stroke="" />
            <text fill="white" x="-41" y={personY + 18} dy="20" strokeWidth="0" onClick={onNodeClick}>
              ERROR
            </text>
          </g>
        ) }
        {showManToggle && renderParentToggle(manParentId, -78 + nodeOffsetX, 'man', nodeDatum.id)}
        {showWomanToggle && renderParentToggle(womanParentId, 78 + nodeOffsetX, 'woman', nodeDatum.id)}
      </g>
    );
  };

  const treeData = useMemo(() => data.map(groupSpouses), [data]);

  // react-d3-tree's "step" path, leaving a spouse group from the child's own couple.
  const stepPath = ({ source, target }) => {
    const link = target.data.attributes?.unknown_parent;
    const spouses = source.data.attributes?.spouses;
    const offset = link
      ? grandparentX(source.data.attributes, link)
      : spouses ? linkSourceX(spouses, target.data.spouseIndex) : centeredLinkOffset;
    const ratio = link && !link.partner_id ? individualBranchBend : horizontalCenter;
    const bend = source.y + (target.y - source.y) * ratio;
    return `M${source.x + offset},${source.y} V${bend} H${target.x} V${target.y}`;
  };

  const relationTargets = useMemo(() => {
    if (!data.length) {
      return [];
    }

    const options = [];
    const walk = (node, depth = 0) => {
      if (node.attributes?.unknown_parent) {
        node.children.forEach((child) => walk(child, depth + nextGeneration));
        return;
      }
      const manName = formatPersonName(node.attributes?.man);
      const womanName = formatPersonName(node.attributes?.woman);
      let label = `Couple ${node.id}`;

      if (manName && womanName) {
        label = `Couple: ${manName} & ${womanName}`;
      } else if (manName) {
        label = `Person: ${manName}`;
      } else if (womanName) {
        label = `Person: ${womanName}`;
      }

      options.push({
        id: node.id,
        label: `${depth > 0 ? `${'—'.repeat(depth)} ` : ''}${label}`,
        people: [node.attributes?.man, node.attributes?.woman].filter((person) => person && !person.deleted)
          .map((person) => ({ name: personName(person), avatar_url: person.avatar_url })),
      });

      if (node.children) {
        node.children.forEach((child) => walk(child, depth + 1));
      }
    };

    data.forEach((root) => walk(root));
    return options;
  }, [data]);

  const handleRelationSubmit = async (event) => {
    event.preventDefault();
    if (isSavingPersonAction) {
      return;
    }
    setRelationError('');
    setIsSavingPersonAction(true);
    try {
      await saveRelation();
    } finally {
      setIsSavingPersonAction(false);
    }
  };

  const saveRelation = async () => {

    if (!selectedNode) {
      setRelationError('Select a relationship type and a target person/couple.');
      return;
    }

    if (isCreatingNewRelation && relationshipType !== 'child' && !newManName.trim() && !newWomanName.trim()) {
      setRelationError('Enter a name for the new couple/person.');
      return;
    }

    if (!isCreatingNewRelation && !relationshipTargetId) {
      setRelationError('Select a relationship type and a target person/couple.');
      return;
    }

    if (isCreatingNewRelation) {
      const trimmedManName = newManName.trim();
      const trimmedWomanName = newWomanName.trim();
      const payload = {
        couple: buildRelationCouplePayload({
          relationshipType, parentRole, manName: trimmedManName, womanName: trimmedWomanName,
          womanMaidenName: newWomanMaidenName,
        }),
        relationship_type: relationshipType,
        parent_role: parentRole,
      };
      if (relationshipType === 'child') {
        payload.parent_id = selectedNode.id;
      } else {
        payload.child_id = selectedNode.id;
      }

      try {
        await axios.post('/api/couples', payload);
      } catch (error) {
        setRelationError(error.response?.data?.error || 'Unable to save the couple.');
        return;
      }
      if (relationshipType === 'parent') {
        await fetchFamilies();
      }
      await fetchTree(selectedFamilyId);
      setIsRelationModalOpen(false);
      setIsCreatingNewRelation(false);
      setNewManName('');
      setNewWomanName('');
      setNewWomanMaidenName('');
      return;
    }

    // The chosen family becomes the parents of one person of the other couple (parentRole picks who).
    const [childFamilyId, parentFamilyId] = relationshipType === 'child'
      ? [relationshipTargetId, selectedNode.id]
      : [selectedNode.id, relationshipTargetId];
    try {
      await axios.post(`/api/couples/${childFamilyId}/relatives`, {
        person_role: parentRole,
        existing_family_id: parentFamilyId,
      });
    } catch (error) {
      setRelationError(error.response?.data?.error || 'Unable to save the relationship.');
      return;
    }
    await refreshTreeAfterPersonAction();
    setIsRelationModalOpen(false);
  };

  const closeRelationModal = () => {
    setIsRelationModalOpen(false);
    setRelationError('');
  };

  const handleFamilySelect = async (value) => {
    setSelectedFamilyId(value);
    setData([]);
    setLoadedRootIds(new Set());
    setSelectedNode(null);
    setSelectedPersonRole(null);
    setIsRelationModalOpen(false);
    return fetchTree(value);
  };

  const selectedNodeData = useMemo(() => {
    if (!selectedNode) {
      return null;
    }

    const findNodeById = (node, targetId) => {
      if (!node) {
        return null;
      }
      if (node.id === targetId) {
        return node;
      }
      if (!node.children) {
        return null;
      }
      for (const child of node.children) {
        const match = findNodeById(child, targetId);
        if (match) {
          return match;
        }
      }
      return null;
    };

    for (const root of data) {
      const match = findNodeById(root, selectedNode.id);
      if (match) {
        return match;
      }
    }

    return selectedNode;
  }, [data, selectedNode]);

  const activePersonRole = selectedNodeData
    ? (selectedPersonRole && selectedNodeData.attributes?.[selectedPersonRole]
      ? selectedPersonRole
      : getPrimaryPersonRole(selectedNodeData))
    : null;
  const selectedPerson = activePersonRole
    ? selectedNodeData?.attributes?.[activePersonRole]
    : null;
  const selectedPersonActions = activePersonRole ? [...personActions, ...grandchildRelationships] : [];

  const resetPersonActionForms = (lastName = '') => {
    setPersonForm({ ...emptyPersonForm, lastName });
    setPairForm({ ...emptyPairForm });
  };

  const closePersonActionModal = () => {
    setPersonAction(null);
    setPersonActionError('');
    parentRequestRef.current += 1;
    setParentOptions(null);
    setExistingPartner(null);
    resetPersonActionForms();
  };

  const fetchPerson = async (id) => (id ? (await axios.get(`/api/people/${id}`)).data : null);

  // Who can be the parents: for a child, the person's own couples; for a sibling or the person
  // themselves, their parents' couples. The form shows the list with a visible default.
  const loadParentOptions = async (personId, role, relationship, defaultKey = null) => {
    const request = parentRequestRef.current + 1;
    parentRequestRef.current = request;
    setParentOptions(null);
    try {
      const person = await fetchPerson(personId);
      let options;
      let key = defaultKey;
      if (childRelationships.includes(relationship)) {
        options = parentChoices(role === 'woman' ? { mother: person } : { father: person });
      } else {
        const [father, mother] = await Promise.all([fetchPerson(person.father_id), fetchPerson(person.mother_id)]);
        options = parentChoices({ father, mother });
        key = parentChoiceKey(person.father_id, person.mother_id);
      }
      if (request !== parentRequestRef.current) {
        return null;
      }
      const chosen = options.find((option) => option.key === key) || options[0];
      setParentOptions(options);
      setParentKey(chosen?.key || '');
      setInitialParentKey(chosen?.key || '');
      return chosen;
    } catch (error) {
      // Options stay unloaded, so Save stays off: no fallback that would pick the parents silently.
      if (request === parentRequestRef.current) {
        setPersonActionError('Unable to load the parents. Close the form and try again.');
      }
      return null;
    }
  };

  // The last name of a new child or sibling follows the chosen father, still editable.
  const chooseParents = (key, relationship) => {
    setParentKey(key);
    const option = parentOptions?.find((choice) => choice.key === key);
    if (relationship) {
      setPersonForm((current) => ({ ...current, lastName: inheritedLastName({ man: option?.father }, relationship) }));
    }
  };

  const renderParentsField = (relationship) => {
    if (parentOptions === null) {
      return <p className="person-action-hint">Loading parents...</p>;
    }
    if (!parentOptions.length) {
      return null;
    }
    return (
      <label className="person-action-parents">
        Parents
        <FamilyTreeSelect
          families={parentOptions.map((option) => ({
            id: option.key,
            name: option.label,
            people: [option.father, option.mother].filter(Boolean)
              .map((parent) => ({ name: personName(parent), avatar_url: parent.avatar_url })),
          }))}
          value={parentKey}
          onChange={(key) => chooseParents(key, relationship)}
          placeholder="Choose parents"
        />
      </label>
    );
  };

  const renderAdminField = (label, field) => (
    <label>
      {label}
      <select value={personForm[field]} onChange={(event) => setPersonForm((current) => ({ ...current, [field]: event.target.value }))}>
        <option value="">—</option>
        {adminUsers.map((adminUser) => (
          <option key={adminUser.id} value={String(adminUser.id)}>{adminUser.name}</option>
        ))}
      </select>
    </label>
  );

  const closePersonEditor = () => {
    setIsPersonEditorOpen(false);
    setIsAddingEditorPartner(false);
    setEditorPartner(emptyEditorPartner);
    parentRequestRef.current += 1;
    setParentOptions(null);
    setCoupleForm(null);
    setEditorChoices(null);
    setExistingParentSearch('');
    setSelectedExistingParentId('');
    setPersonActionError('');
  };

  useDismissOnOutsideClick(Boolean(personAction), personActionModalRef, closePersonActionModal);
  useDismissOnOutsideClick(isPersonEditorOpen && !cropRequest && !pendingLink, personEditorRef, closePersonEditor);
  useDismissOnOutsideClick(isRelationModalOpen, relationModalRef, closeRelationModal);

  useEffect(() => {
    if (!isPersonEditorOpen) {
      return undefined;
    }

    let dragDepth = 0;
    const hasFiles = (event) => event.dataTransfer?.types.includes('Files');

    const handleDragEnter = (event) => {
      if (!hasFiles(event)) {
        return;
      }
      dragDepth += 1;
      setIsPhotoDragActive(true);
    };

    const handleDragOver = (event) => {
      if (!hasFiles(event)) {
        return;
      }
      event.preventDefault();
      event.dataTransfer.dropEffect = 'copy';
    };

    const handleDragLeave = (event) => {
      if (!hasFiles(event)) {
        return;
      }
      dragDepth -= 1;
      if (dragDepth === 0) {
        setIsPhotoDragActive(false);
      }
    };

    const handleDrop = (event) => {
      if (!hasFiles(event)) {
        return;
      }
      event.preventDefault();
      dragDepth = 0;
      setIsPhotoDragActive(false);
      const photo = Array.from(event.dataTransfer.files).find((file) => file.type.startsWith('image/'));
      openCropModal(activePersonRole, photo);
    };

    window.addEventListener('dragenter', handleDragEnter);
    window.addEventListener('dragover', handleDragOver);
    window.addEventListener('dragleave', handleDragLeave);
    window.addEventListener('drop', handleDrop);
    return () => {
      window.removeEventListener('dragenter', handleDragEnter);
      window.removeEventListener('dragover', handleDragOver);
      window.removeEventListener('dragleave', handleDragLeave);
      window.removeEventListener('drop', handleDrop);
      setIsPhotoDragActive(false);
    };
  }, [isPersonEditorOpen, activePersonRole]);

  const openRelativeCreation = (relationship) => {
    if (!selectedNodeData || !activePersonRole || selectedPerson?.deleted) {
      return;
    }

    resetPersonActionForms(inheritedLastName(selectedNodeData.attributes, relationship));
    setIsPersonEditorOpen(false);
    setPersonActionError('');
    parentRequestRef.current += 1;
    setParentOptions([]);
    setPartnerSearch('');
    setExistingPartner(null);
    setPersonAction({
      type: 'relative',
      nodeId: selectedNodeData.id,
      personId: selectedPerson.person_id,
      personRole: activePersonRole,
      relationship,
    });
    if ([...childRelationships, ...siblingRelationships].includes(relationship) && selectedPerson.person_id) {
      // From a pair card the default is that pair; it is shown, never applied silently.
      const { man, woman } = selectedNodeData.attributes;
      loadParentOptions(selectedPerson.person_id, activePersonRole, relationship, parentChoiceKey(man?.person_id, woman?.person_id))
        .then((option) => option && setPersonForm((current) => ({
          ...current,
          lastName: inheritedLastName({ man: option.father }, relationship),
        })));
    }
  };

  const openSpouseCreation = () => {
    const partnerRole = activePersonRole === 'man' ? 'woman' : 'man';
    resetPersonActionForms(partnerRole === 'woman' ? inheritedLastName({ man: selectedPerson }, 'wife') : '');
    setPartnerSearch('');
    setExistingPartner(null);
    setIsPersonEditorOpen(false);
    setPersonActionError('');
    setPersonAction({ type: 'spouse', personId: selectedPerson.person_id, partnerRole });
  };

  const searchPeople = useCallback(
    async (query) => (await axios.get('/api/people', { params: { q: query } })).data,
    [],
  );
  const isPickingPerson = ['spouse', 'relative'].includes(personAction?.type);
  const { results: foundPeople, isSearching: isSearchingPeople } = useRemoteSearch(
    isPickingPerson ? partnerSearch : '',
    searchPeople,
  );
  const partnerResults = useMemo(() => {
    if (!isPickingPerson || !partnerSearch.trim()) {
      return [];
    }
    const gender = isWomanRelationship(personAction.relationship) ? 'female' : 'male';
    return foundPeople.filter((person) => person.id !== personAction.personId
      && (!(isAddingAncestor || isAddingGrandchild) || person.gender === gender));
  }, [foundPeople, isPickingPerson, partnerSearch, personAction, isAddingAncestor, isAddingGrandchild]);

  const { results: foundParentFamilies } = useRemoteSearch(existingParentSearch, searchFamilies);
  const existingParentFamilies = useMemo(
    () => (existingParentSearch.trim() ? foundParentFamilies : families)
      .filter((family) => family.id !== selectedNodeData?.id)
      .slice(0, existingFamilyLimit),
    [families, foundParentFamilies, existingParentSearch, selectedNodeData?.id],
  );

  const handleExistingParentSubmit = async (event) => {
    event.preventDefault();
    if (!selectedExistingParentId) {
      setPersonActionError('Choose a family.');
      return;
    }

    try {
      setIsSavingPersonAction(true);
      setPersonActionError('');
      await axios.post(`/api/couples/${selectedNodeData.id}/relatives`, {
        person_role: activePersonRole,
        existing_family_id: selectedExistingParentId,
      });
      await refreshTreeAfterPersonAction();
      closePersonEditor();
    } catch (error) {
      setPersonActionError(error.response?.data?.error || 'Unable to connect this family.');
    } finally {
      setIsSavingPersonAction(false);
    }
  };

  const handlePersonEditSubmit = async (event) => {
    event.preventDefault();

    try {
      setIsSavingPersonAction(true);
      setPersonActionError('');
      const personId = selectedPerson.person_id;
      const genderChanged = personForm.gender !== selectedPerson.gender;
      const parents = parentKey !== initialParentKey && parentOptions?.find((option) => option.key === parentKey);
      // One request, so the person and their new parents are saved together or not at all.
      await axios.patch(`/api/people/${personId}`, {
        person: {
          ...buildReplacementPayload({ role: activePersonRole, person: personForm, pair: {} })[activePersonRole],
          ...buildContactPayload(personForm),
          third_name: personForm.thirdName.trim(),
          city: personForm.city.trim(),
          birth_place: personForm.birthPlace.trim(),
          ...baptismPayload(personForm),
          gender: personForm.gender,
          ...(personForm.gender === 'female' && { maiden_name: personForm.maidenName.trim() }),
          adopted: personForm.adopted,
          deceased: personForm.deceased,
          ...(parents && { father_id: parents.father?.id || '', mother_id: parents.mother?.id || '' }),
          ...buildAuthorshipPayload(personForm),
        },
      });
      if (coupleForm) {
        await axios.patch(`/api/people/${personId}/couples/${selectedNodeData.id}`, {
          couple: {
            start_date: normalizePersonDate(coupleForm.startDate) ?? coupleForm.startDate.trim(),
            end_date: normalizePersonDate(coupleForm.endDate) ?? coupleForm.endDate.trim(),
            position: coupleForm.position,
          },
        });
      }
      if (isAddingEditorPartner) {
        const partnerRole = personForm.gender === 'female' ? 'man' : 'woman';
        await axios.post(`/api/people/${personId}/couples`, buildPartnerPayload({
          partnerRole,
          person: { ...editorPartner, birthDate: '', endDate: '' },
        }));
      }
      if (genderChanged && personForm.gender) {
        setSelectedPersonRole(personForm.gender === 'female' ? 'woman' : 'man');
      }
      await refreshTreeAfterPersonAction();
      closePersonEditor();
    } catch (error) {
      setPersonActionError(error.response?.data?.error || 'Unable to save the person.');
    } finally {
      setIsSavingPersonAction(false);
    }
  };

  const openPersonReplacement = (node, role = null) => {
    setSelectedNode(node);
    setSelectedPersonRole(role);
    resetPersonActionForms(role === 'woman' ? inheritedLastName(node.attributes, 'wife') : '');
    setPersonActionError('');
    setPersonAction({ type: 'replace', nodeId: node.id, role });
  };

  const refreshTreeAfterPersonAction = async () => {
    await fetchFamilies();
    return fetchTree(selectedFamilyId);
  };

  const handlePersonActionSubmit = async (event) => {
    event.preventDefault();
    setPersonActionError('');

    if (personAction.type === 'relative' && parentOptions === null) {
      return;
    }
    const parents = parentOptions?.find((option) => option.key === parentKey);
    try {
      setIsSavingPersonAction(true);
      if (personAction.type === 'spouse') {
        await axios.post(
          `/api/people/${personAction.personId}/couples`,
          buildPartnerPayload({ partnerRole: personAction.partnerRole, person: personForm, existingPartnerId: existingPartner?.id }),
        );
        await refreshTreeAfterPersonAction();
      } else if (personAction.type === 'relative' && parents && existingPartner) {
        const father = parents.father?.id || null;
        const mother = parents.mother?.id || null;
        const hasOtherParents = (existingPartner.father_id || existingPartner.mother_id)
          && (existingPartner.father_id !== father || existingPartner.mother_id !== mother);
        if (hasOtherParents && !window.confirm(`${personName(existingPartner) || 'This person'} already has other parents. Replace them?`)) {
          return;
        }
        await axios.patch(`/api/people/${existingPartner.id}`, { person: { father_id: father || '', mother_id: mother || '' } });
        await refreshTreeAfterPersonAction();
      } else if (personAction.type === 'relative' && parents) {
        await axios.post('/api/people', buildPersonPayload({ relationship: personAction.relationship, person: personForm, parents }));
        await refreshTreeAfterPersonAction();
      } else if (personAction.type === 'relative') {
        await axios.post(
          `/api/couples/${personAction.nodeId}/relatives`,
          buildRelativePayload({
            personRole: personAction.personRole,
            relationship: personAction.relationship,
            person: personForm,
            existingAncestorId: isAddingAncestor ? existingPartner?.id : undefined,
            existingGrandchildId: isAddingGrandchild ? existingPartner?.id : undefined,
          }),
        );
        await refreshTreeAfterPersonAction();
      } else {
        const attributes = buildReplacementPayload({
          role: personAction.role,
          person: personForm,
          pair: pairForm,
        });
        if (!Object.values(attributes).some((person) => person.first_name || person.last_name)) {
          setPersonActionError('Enter a first or last name.');
          return;
        }
        await axios.patch(`/api/couples/${personAction.nodeId}`, { couple: attributes });
        await refreshTreeAfterPersonAction();
      }
      closePersonActionModal();
    } catch (error) {
      setPersonActionError(error.response?.data?.error || 'Unable to save the person.');
    } finally {
      setIsSavingPersonAction(false);
    }
  };

  const handleDeleteSelectedPerson = async () => {
    if (!selectedNodeData || !activePersonRole || selectedPerson?.deleted) {
      return;
    }

    const roleLabel = activePersonRole === 'man' ? 'husband' : 'wife';
    if (!window.confirm(`Mark this ${roleLabel} as deleted?`)) {
      return;
    }

    try {
      setIsSavingPersonAction(true);
      setPersonActionError('');
      await axios.delete(`/api/people/${selectedPerson.person_id}`);
      await refreshTreeAfterPersonAction();
    } catch (error) {
      setPersonActionError(error.response?.data?.error || 'Unable to delete the person.');
    } finally {
      setIsSavingPersonAction(false);
    }
  };

  const handleHardDeleteSelectedPerson = async () => {
    const name = personName(selectedPerson) || 'this person';
    if (!window.confirm(`Delete ${name} permanently? Couples left empty are deleted too. This cannot be undone.`)) {
      return;
    }

    try {
      setIsSavingPersonAction(true);
      setPersonActionError('');
      await axios.delete(`/api/people/${selectedPerson.person_id}/hard_delete`);
      closePersonEditor();
      setSelectedNode(null);
      setSelectedPersonRole(null);
      const loadedFamilies = await fetchFamilies();
      if (loadedFamilies?.some((family) => family.id === selectedFamilyId)) {
        await fetchTree(selectedFamilyId);
      } else {
        await handleFamilySelect('');
      }
    } catch (error) {
      setPersonActionError(error.response?.data?.error || 'Unable to delete the person.');
    } finally {
      setIsSavingPersonAction(false);
    }
  };

  const handleDeleteAvatar = async () => {
    if (!selectedPerson?.avatar_url || !window.confirm('Delete this person\'s photo?')) {
      return;
    }

    try {
      setIsUploading(true);
      setPersonActionError('');
      await deleteAvatar(selectedPerson.person_id);
      await reloadTree();
    } catch (error) {
      setPersonActionError(error.response?.data?.error || 'Unable to delete the photo.');
    } finally {
      setIsUploading(false);
    }
  };

  const renderPersonDateField = (label, field) => (
    <PersonDateField
      label={label}
      value={personForm[field]}
      onChange={(value) => setPersonForm((current) => ({ ...current, [field]: value }))}
    />
  );

  const renderDeceasedField = () => (
    <label className="person-action-checkbox">
      <input
        type="checkbox"
        checked={personForm.deceased}
        onChange={(event) => setPersonForm((current) => ({ ...current, deceased: event.target.checked }))}
      />
      Deceased (date unknown)
    </label>
  );

  const renderAdoptedField = () => (
    <label className="person-action-checkbox">
      <input
        type="checkbox"
        checked={personForm.adopted}
        onChange={(event) => setPersonForm((current) => ({ ...current, adopted: event.target.checked }))}
      />
      Adopted
    </label>
  );

  const pendingInstagramReview = isPendingInstagramReviewOpen && (
    <PendingInstagramPeople
      onClose={closePendingInstagramReview}
      onApproved={handlePeopleImported}
      onAssigned={() => fetchTree(selectedFamilyId)}
    />
  );
  const photoUpload = isPhotoUploadOpen && <LoosePhotosModal onAvatarChange={reloadTree} onClose={closePhotoUpload} />;
  const activityFeed = isActivityFeedOpen && (
    <ActivityFeedPage onClose={closeActivityFeed} onOpenPerson={openPersonInTree} />
  );

  const globalSearch = (
    <GlobalSearch personPath={personTreePath} onOpenFamily={handleFamilySelect} onOpenPerson={openPersonInTree} />
  );

  if (!selectedFamilyId) {
    return (
      <div className="family-picker">
        <div className="family-picker-card">
          <ThemeToggle
            className="theme-toggle--block"
            value={themePreference}
            onChange={chooseTheme}
          />
          <h2>Select a family tree</h2>
          <p>Choose the family you want to explore.</p>
          <FamilyTreeSelect
            className="family-tree-select--picker"
            families={families}
            value={selectedFamilyId}
            onChange={handleFamilySelect}
            search={searchFamilies}
            disabled={isLoadingFamilies || families.length === 0}
            placeholder={isLoadingFamilies ? 'Loading families...' : 'Select a family'}
          />
          {families.length === 0 && !isLoadingFamilies && (
            <>
              <p className="family-picker-empty">No families available yet.</p>
              <button
                type="button"
                className="family-picker-import"
                onClick={openImportModal}
              >
                Import GEDCOM file
              </button>
            </>
          )}
          <button type="button" className="family-picker-import" onClick={openNewPersonModal}>
            Add person
          </button>
          <button type="button" className="family-picker-import" onClick={openActivityFeed}>
            Changes feed
          </button>
          <button type="button" className="family-picker-import" onClick={openPhotoUpload}>
            Photos without a person
          </button>
          <a className="family-picker-import" href={documentsPagePath}>Documents</a>
          <button type="button" className="family-picker-import" onClick={openPhotoSearch}>
            Find person by Instagram link
          </button>
          <button type="button" className="family-picker-import" onClick={openPendingInstagramReview}>
            Pending Instagram People
          </button>
          <button type="button" className="family-picker-import" onClick={openFaceComparison}>
            Face comparison test
          </button>
          <button type="button" className="login-sign-out" onClick={onSignOut}>
            Sign out
          </button>
        </div>
        {isImportModalOpen && <GedcomImportModal onClose={closeImportModal} onImported={handleGedcomImported} />}
        {isNewPersonModalOpen && (
          <NewPersonModal onClose={closeNewPersonModal} onCreated={handlePersonCreated} onImported={handlePeopleImported} />
        )}
        {isPhotoSearchOpen && (
          <PhotoSearchModal onClose={closePhotoSearch} onOpenPerson={handleOpenPersonTree} />
        )}
        {isFaceComparisonOpen && <FaceComparisonModal onClose={closeFaceComparison} />}
        {pendingInstagramReview}
        {photoUpload}
        {activityFeed}
        {globalSearch}
      </div>
    );
  }

  return (
    <div className="tree-page" ref={treePageRef}>
      <button
        type="button"
        className="sidebar-toggle"
        onClick={toggleSidebar}
        title="Toggle sidebar"
        aria-label="Toggle sidebar"
        aria-pressed={isSidebarOpen}
      >
        <span aria-hidden="true">{isSidebarOpen ? '⟨' : '⟩'}</span>
        <span className="sidebar-toggle-label">Sidebar</span>
      </button>
      <div
        className={`avatar-panel${isSidebarOpen ? '' : ' avatar-panel--collapsed'}${isSidebarResizing ? ' avatar-panel--resizing' : ''}`}
        style={{ '--sidebar-width': `${sidebarWidth}px` }}
        aria-hidden={!isSidebarOpen}
      >
        <h3>Family tree</h3>
        <FamilyTreeSelect
          className="family-tree-select--sidebar"
          families={families}
          value={selectedFamilyId}
          onChange={handleFamilySelect}
          search={searchFamilies}
          disabled={isLoadingFamilies}
        />
        <h3>Selected person</h3>
        {selectedPerson ? (
          <div className={`selected-person${selectedPerson.deleted ? ' selected-person--deleted' : ''}`}>
            <div className="selected-person-identity">
              <div className="selected-person-avatar">
                {selectedPerson.deleted ? (
                  <span>Deleted</span>
                ) : (
                  <PersonAvatar
                    url={selectedPerson.avatar_url}
                    name={personName(selectedPerson)}
                    size={sidebarAvatarSize}
                    className="selected-person-photo"
                  />
                )}
              </div>
              <div>
                <p className="selected-person-name">
                  {selectedPerson.deleted ? 'Deleted person' : formatPersonName(selectedPerson) || 'Unknown'}
                </p>
                {selectedPerson.last_name && (
                  <p className="selected-person-subtitle">{selectedPerson.last_name}</p>
                )}
                {activePersonRole && (
                  <span className={`selected-person-role selected-person-role--${activePersonRole}`}>
                    {activePersonRole === 'man' ? 'Man' : 'Woman'}
                  </span>
                )}
              </div>
            </div>
            {selectedPerson.person_id && (
              <div className="selected-person-actions">
                <button
                  type="button"
                  className="selected-person-search"
                  aria-haspopup="dialog"
                  onClick={() => setSearchAncestor(selectedPerson)}
                >
                  Search descendants
                </button>
                {!selectedPerson.deleted && (
                  <button
                    type="button"
                    className="selected-person-search"
                    aria-haspopup="dialog"
                    onClick={() => setDocumentsFamily(familyOfNode(selectedNodeData))}
                  >
                    Family documents
                  </button>
                )}
              </div>
            )}
            {!selectedPerson.deleted && (
              <PersonDetailsList person={selectedPerson} />
            )}
            <div className="selected-person-actions">
              {selectedPerson.deleted ? (
                <button
                  type="button"
                  onClick={() => openPersonReplacement(selectedNodeData, activePersonRole)}
                >
                  + Add replacement
                </button>
              ) : (
                <>
                  {selectedPersonActions.map((action) => (
                    <button
                      type="button"
                      key={action}
                      className={action === 'partner' ? 'selected-person-partner' : undefined}
                      onClick={() => {
                        if (action === 'partner') {
                          openSpouseCreation();
                          return;
                        }
                        openRelativeCreation(action);
                      }}
                    >
                      + {relativeLabels[action]}
                    </button>
                  ))}
                  <button
                    type="button"
                    className="selected-person-delete"
                    onClick={handleDeleteSelectedPerson}
                    disabled={isSavingPersonAction}
                  >
                    Delete person
                  </button>
                </>
              )}
            </div>
          </div>
        ) : (
          <p className="avatar-panel-empty">Select a node to see details.</p>
        )}
        {personActionError && !personAction && (
          <p className="person-action-error">{personActionError}</p>
        )}
        <h3>Avatar</h3>
        {selectedPerson && !selectedPerson.deleted && (
          <ProfileLinkField
            key={selectedPerson.person_id}
            personId={selectedPerson.person_id}
            instagramUrls={selectedPerson.instagram_urls || []}
            facebookUrls={selectedPerson.facebook_urls || []}
            odnoklassnikiUrls={selectedPerson.odnoklassniki_urls || []}
            onSaved={() => fetchTree(selectedFamilyId)}
          />
        )}
        {selectedPerson && !selectedPerson.deleted ? (
          <>
            <div className="avatar-paste" tabIndex={0} onPaste={handleAvatarPaste} data-avatar-paste>
              <p>Click here and paste an image, or choose a file.</p>
              <input
                type="file"
                accept="image/*"
                aria-label={`Avatar for ${formatPersonName(selectedPerson) || 'person'}`}
                onChange={handleAvatarFileSelect}
                disabled={isUploading}
              />
            </div>
            {selectedPerson.avatar_url && (
              <button
                type="button"
                className="avatar-delete"
                onClick={handleDeleteAvatar}
                disabled={isUploading}
              >
                Delete photo
              </button>
            )}
          </>
        ) : (
          <p>Select a person to upload a photo.</p>
        )}
        <div
          className="avatar-panel-resizer"
          role="separator"
          aria-orientation="vertical"
          aria-label="Resize sidebar"
          onMouseDown={handleSidebarResizeStart}
          onTouchStart={handleSidebarResizeStart}
        />
      </div>
      {pendingLink && (
        <GrandchildParentModal
          link={pendingLink}
          onClose={() => setPendingLink(null)}
          onSaved={async () => {
            const root = await refreshTreeAfterPersonAction();
            if (selectedPerson?.person_id !== pendingLink.grandchild_id) return;
            if (!findPersonNode(root, pendingLink.grandchild_id)) {
              closePersonEditor();
              setSelectedNode(null);
              setSelectedPersonRole(null);
            } else if (isPersonEditorOpen) {
              await loadParentOptions(selectedPerson.person_id, activePersonRole, 'self');
            }
          }}
        />
      )}
      {isPersonEditorOpen && selectedPerson && !selectedPerson.deleted && (
        <div
          className="person-editor-overlay"
          role="dialog"
          aria-modal="true"
          aria-label={`Edit ${formatPersonName(selectedPerson)}`}
        >
          <div className="person-editor-star" ref={personEditorRef}>
            <div className="person-editor-direction person-editor-direction--parent">
              <button type="button" onClick={() => setEditorChoices(editorChoices === 'parent' ? null : 'parent')}>
                ↑ Add parent
              </button>
              <button
                type="button"
                aria-label="Add possible ancestor"
                aria-expanded={editorChoices === 'ancestor'}
                onClick={() => setEditorChoices(editorChoices === 'ancestor' ? null : 'ancestor')}
              >
                ↑ Add possible ancestor
              </button>
              {editorChoices === 'ancestor' && (
                <div className="person-editor-choices">
                  <button type="button" onClick={() => openRelativeCreation('male_ancestor')}>Male ancestor</button>
                  <button type="button" onClick={() => openRelativeCreation('female_ancestor')}>Female ancestor</button>
                </div>
              )}
              {editorChoices === 'parent' && (
                <div className="person-editor-choices">
                  <button type="button" onClick={() => openRelativeCreation('mother')}>Mother</button>
                  <button type="button" onClick={() => openRelativeCreation('father')}>Father</button>
                  <button
                    type="button"
                    onClick={() => {
                      setEditorChoices('existing-parent');
                      setPersonActionError('');
                    }}
                  >
                    Choose existing family
                  </button>
                </div>
              )}
              {editorChoices === 'existing-parent' && (
                <form className="existing-parent-form" onSubmit={handleExistingParentSubmit}>
                  <div className="existing-parent-form-header">
                    <strong>Choose existing family</strong>
                    <button type="button" onClick={() => setEditorChoices('parent')} aria-label="Back to parent choices">←</button>
                  </div>
                  <input
                    type="search"
                    value={existingParentSearch}
                    onChange={(event) => {
                      setExistingParentSearch(event.target.value);
                      setSelectedExistingParentId('');
                    }}
                    placeholder="Search by person or family name"
                    aria-label="Search existing families"
                    autoFocus
                  />
                  <div className="existing-parent-results" aria-label="Existing families">
                    {existingParentFamilies.map((family) => (
                      <button
                        type="button"
                        key={family.id}
                        className={selectedExistingParentId === family.id ? 'is-selected' : ''}
                        onClick={() => setSelectedExistingParentId(family.id)}
                        aria-pressed={selectedExistingParentId === family.id}
                      >
                        <PersonAvatars people={family.people} />
                        <span>{family.name}</span>
                      </button>
                    ))}
                    {!existingParentFamilies.length && <span>No families found</span>}
                  </div>
                  {personActionError && <p className="person-action-error">{personActionError}</p>}
                  <button type="submit" className="existing-parent-submit" disabled={!selectedExistingParentId || isSavingPersonAction}>
                    {isSavingPersonAction ? 'Connecting...' : 'Use selected family'}
                  </button>
                </form>
              )}
            </div>
            <div className="person-editor-direction person-editor-direction--daughter">
              <button type="button" onClick={() => openRelativeCreation('daughter')}>← Add daughter</button>
            </div>
            <div className="person-editor-card">
              <div className="person-action-header">
                <div>
                  <span className="person-action-kicker">Family tree</span>
                  <h3>{formatPersonName(selectedPerson) || 'Person'}</h3>
                </div>
                <div className="person-action-header-buttons">
                  <a className="person-page-link" href={personPagePath(selectedPerson.person_id)} target="_blank">
                    Open page
                    <Icon name="external" />
                  </a>
                  <button
                    type="button"
                    onClick={copyPersonId}
                    aria-label="Copy UUID"
                    title={copiedPersonId === selectedPerson.person_id ? 'UUID copied' : 'Copy UUID'}
                    data-copy-person-id
                  >
                    {copiedPersonId === selectedPerson.person_id ? '✓' : '⧉'}
                  </button>
                  <button type="button" onClick={closePersonEditor} aria-label="Close">✕</button>
                </div>
              </div>
              <PersonNameTokens key={selectedPerson.person_id} personId={selectedPerson.person_id} />
              {selectedPerson.pending_grandparents?.length > 0 && (
                <section className="person-relative-suggestions" aria-label="Known grandparents">
                  <h4>Parent unknown</h4>
                  <ul>
                    {selectedPerson.pending_grandparents.map((link) => (
                      <li key={link.grandparent_id}>
                        <span>Grandchild of {link.grandparent_name}</span>
                        <button type="button" onClick={() => setPendingLink(link)}>Choose parent</button>
                      </li>
                    ))}
                  </ul>
                </section>
              )}
              <PersonRelativeSuggestions
                key={`relatives-${selectedPerson.person_id}`}
                personId={selectedPerson.person_id}
                onAccepted={refreshTreeAfterPersonAction}
              />
              {selectedPerson.possible_ancestors?.length > 0 && (
                <section className="person-possible-ancestors" aria-label="Possible ancestors">
                  <h4>Possible ancestors</h4>
                  <p className="person-action-note">Exact relationship unknown.</p>
                  <ul>
                    {selectedPerson.possible_ancestors.map((ancestor) => (
                      <li key={ancestor.id}>
                        <a href={`?person=${ancestor.id}&edit=1`}>
                          <PersonAvatar url={ancestor.avatar_url} name={ancestor.name} />
                          {ancestor.name}
                        </a>
                      </li>
                    ))}
                  </ul>
                </section>
              )}
              <PersonPhotos
                key={`photos-${selectedPerson.person_id}`}
                basePath={`/api/people/${selectedPerson.person_id}`}
                onAvatarChange={reloadTree}
              />
              <PersonHistory key={`history-${selectedPerson.person_id}`} personId={selectedPerson.person_id} />
              <form className="person-action-form" onSubmit={handlePersonEditSubmit}>
                <div className="person-action-fields">
                  <label>
                    First name
                    <input type="text" value={personForm.firstName} onChange={(event) => setPersonForm((current) => ({ ...current, firstName: event.target.value }))} autoFocus />
                  </label>
                  <label>
                    Last name
                    <input type="text" value={personForm.lastName} onChange={(event) => setPersonForm((current) => ({ ...current, lastName: event.target.value }))} />
                  </label>
                  <label>
                    Third name (patronymic)
                    <input type="text" value={personForm.thirdName} onChange={(event) => setPersonForm((current) => ({ ...current, thirdName: event.target.value }))} />
                  </label>
                  <label>
                    Gender
                    <select value={personForm.gender} onChange={(event) => setPersonForm((current) => ({ ...current, gender: event.target.value }))}>
                      <option value="">Unknown</option>
                      <option value="male">Male</option>
                      <option value="female">Female</option>
                    </select>
                  </label>
                  {personForm.gender === 'female' && (
                    <label>
                      Maiden name
                      <input type="text" value={personForm.maidenName} onChange={(event) => setPersonForm((current) => ({ ...current, maidenName: event.target.value }))} />
                    </label>
                  )}
                  {renderPersonDateField('Birth date', 'birthDate')}
                  {renderPersonDateField('End date', 'endDate')}
                  {renderAdoptedField()}
                  {renderDeceasedField()}
                  <label>
                    Birthplace
                    <input type="text" value={personForm.birthPlace} onChange={(event) => setPersonForm((current) => ({ ...current, birthPlace: event.target.value }))} />
                  </label>
                  <label>
                    City
                    <input type="text" value={personForm.city} onChange={(event) => setPersonForm((current) => ({ ...current, city: event.target.value }))} />
                  </label>
                  <label>
                    Phone
                    <input type="tel" value={personForm.phone} onChange={(event) => setPersonForm((current) => ({ ...current, phone: event.target.value }))} />
                  </label>
                  <label>
                    Instagram links, one per line
                    <textarea wrap="off" placeholder="https://instagram.com/…" value={personForm.instagramUrls} onChange={(event) => setPersonForm((current) => ({ ...current, instagramUrls: event.target.value }))} />
                  </label>
                  <label>
                    Facebook links, one per line
                    <textarea wrap="off" placeholder="https://facebook.com/…" value={personForm.facebookUrls} onChange={(event) => setPersonForm((current) => ({ ...current, facebookUrls: event.target.value }))} />
                  </label>
                  <label>
                    Odnoklassniki links, one per line
                    <textarea wrap="off" placeholder="https://ok.ru/profile/…" value={personForm.odnoklassnikiUrls} onChange={(event) => setPersonForm((current) => ({ ...current, odnoklassnikiUrls: event.target.value }))} />
                  </label>
                  <label>
                    Telegram
                    <input type="url" placeholder="https://t.me/…" value={personForm.telegramUrl} onChange={(event) => setPersonForm((current) => ({ ...current, telegramUrl: event.target.value }))} />
                  </label>
                  {renderAdminField('Created by', 'createdById')}
                  {renderAdminField('Edited by', 'editedById')}
                  {renderParentsField()}
                  <BaptismFields
                    key={`baptism-${selectedPerson.person_id}`}
                    value={{
                      baptismDate: personForm.baptismDate,
                      baptismPlace: personForm.baptismPlace,
                      godparents: personForm.godparents,
                    }}
                    onChange={(baptism) => setPersonForm((current) => ({ ...current, ...baptism }))}
                    excludePersonId={selectedPerson.person_id}
                    isSaving={isSavingPersonAction}
                  />
                  <label className="person-action-checkbox person-action-wide">
                    <input
                      type="checkbox"
                      checked={isAddingEditorPartner}
                      onChange={(event) => setIsAddingEditorPartner(event.target.checked)}
                    />
                    Add a partner in this form
                  </label>
                  {isAddingEditorPartner && (
                    <fieldset className="person-action-relationship person-action-wide">
                      <legend>New partner</legend>
                      <div className="person-action-fields">
                        <label>
                          First name
                          <input
                            type="text"
                            value={editorPartner.firstName}
                            onChange={(event) => setEditorPartner((current) => ({ ...current, firstName: event.target.value }))}
                          />
                        </label>
                        <label>
                          Last name
                          <input
                            type="text"
                            value={editorPartner.lastName}
                            onChange={(event) => setEditorPartner((current) => ({ ...current, lastName: event.target.value }))}
                          />
                        </label>
                        {personForm.gender === 'male' && (
                          <label>
                            Maiden name
                            <input
                              type="text"
                              value={editorPartner.maidenName}
                              onChange={(event) => setEditorPartner((current) => ({ ...current, maidenName: event.target.value }))}
                            />
                          </label>
                        )}
                      </div>
                    </fieldset>
                  )}
                </div>
                {coupleForm && (
                  <fieldset className="person-action-relationship">
                    <legend>
                      Relationship with {formatPersonName(selectedNodeData.attributes[activePersonRole === 'man' ? 'woman' : 'man']) || 'partner'}
                    </legend>
                    <PersonDateField
                      label="Start date"
                      value={coupleForm.startDate}
                      onChange={(value) => setCoupleForm((current) => ({ ...current, startDate: value }))}
                    />
                    <PersonDateField
                      label="End date"
                      value={coupleForm.endDate}
                      onChange={(value) => setCoupleForm((current) => ({ ...current, endDate: value }))}
                    />
                    <label>
                      Order among their relationships
                      <input
                        type="number"
                        min="0"
                        value={coupleForm.position}
                        placeholder="By start date"
                        onChange={(event) => setCoupleForm((current) => ({ ...current, position: event.target.value }))}
                      />
                    </label>
                  </fieldset>
                )}
                {personActionError && <p className="person-action-error">{personActionError}</p>}
                <div className="person-action-footer">
                  <button
                    type="button"
                    onClick={handleHardDeleteSelectedPerson}
                    className="person-action-delete"
                    disabled={isSavingPersonAction}
                  >
                    Delete permanently
                  </button>
                  <button type="button" onClick={closePersonEditor} className="person-action-cancel">Cancel</button>
                  <button type="submit" className="person-action-save" disabled={isSavingPersonAction}>
                    {isSavingPersonAction ? 'Saving...' : 'Save changes'}
                  </button>
                </div>
              </form>
            </div>
            <div className="person-editor-direction person-editor-direction--son">
              <button type="button" onClick={() => openRelativeCreation('son')}>Add son →</button>
            </div>
            <div className="person-editor-direction person-editor-direction--child">
              <button type="button" onClick={() => setEditorChoices(editorChoices === 'child' ? null : 'child')}>
                ↓ Add child
              </button>
              {editorChoices === 'child' && (
                <div className="person-editor-choices">
                  <button type="button" onClick={() => openRelativeCreation('daughter')}>Daughter</button>
                  <button type="button" onClick={() => openRelativeCreation('son')}>Son</button>
                </div>
              )}
              <button
                type="button"
                aria-expanded={editorChoices === 'grandchild'}
                onClick={() => setEditorChoices(editorChoices === 'grandchild' ? null : 'grandchild')}
              >
                ↓ Add grandchild
              </button>
              {editorChoices === 'grandchild' && (
                <div className="person-editor-choices">
                  <button type="button" onClick={() => openRelativeCreation('granddaughter')}>Granddaughter</button>
                  <button type="button" onClick={() => openRelativeCreation('grandson')}>Grandson</button>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
      {isPhotoDragActive && (
        <div className="photo-drop-indicator">
          <span>Drop photo for {formatPersonName(selectedPerson) || 'this person'}</span>
        </div>
      )}
      {personAction && (
        <div className="person-action-overlay" role="dialog" aria-modal="true">
          <div className="person-action-modal" ref={personActionModalRef}>
            <div className="person-action-header">
              <div>
                <span className="person-action-kicker">Family tree</span>
                <h3>
                  {personAction.type === 'relative'
                    ? `Add ${relativeLabels[personAction.relationship]}`
                    : personAction.type === 'spouse'
                      ? `Add ${personAction.partnerRole === 'woman' ? 'wife' : 'husband'}`
                      : personAction.role
                      ? `Add new ${personAction.role === 'man' ? 'husband' : 'wife'}`
                      : 'Add new couple'}
                </h3>
              </div>
              <button type="button" onClick={closePersonActionModal} aria-label="Close">
                ✕
              </button>
            </div>
            <form className="person-action-form" onSubmit={handlePersonActionSubmit}>
              {isAddingAncestor && (
                <p className="person-action-note">The exact relationship will be marked as unknown.</p>
              )}
              {isAddingGrandchild && (
                <p className="person-action-note">
                  Grandchild of <strong>{personName(selectedPerson)}</strong>. You can choose the parent later in the tree.
                </p>
              )}
              {personAction.type === 'replace' && !personAction.role ? (
                <div className="person-action-pair-grid">
                  <fieldset>
                    <legend>Husband</legend>
                    <label>
                      First name
                      <input
                        type="text"
                        value={pairForm.manFirstName}
                        onChange={(event) => setPairForm((current) => ({
                          ...current,
                          manFirstName: event.target.value,
                        }))}
                      />
                    </label>
                    <label>
                      Last name
                      <input
                        type="text"
                        value={pairForm.manLastName}
                        onChange={(event) => setPairForm((current) => ({
                          ...current,
                          manLastName: event.target.value,
                        }))}
                      />
                    </label>
                  </fieldset>
                  <fieldset>
                    <legend>Wife</legend>
                    <label>
                      First name
                      <input
                        type="text"
                        value={pairForm.womanFirstName}
                        onChange={(event) => setPairForm((current) => ({
                          ...current,
                          womanFirstName: event.target.value,
                        }))}
                      />
                    </label>
                    <label>
                      Last name
                      <input
                        type="text"
                        value={pairForm.womanLastName}
                        onChange={(event) => setPairForm((current) => ({
                          ...current,
                          womanLastName: event.target.value,
                        }))}
                      />
                    </label>
                    <label>
                      Maiden name
                      <input
                        type="text"
                        value={pairForm.womanMaidenName}
                        onChange={(event) => setPairForm((current) => ({
                          ...current,
                          womanMaidenName: event.target.value,
                        }))}
                      />
                    </label>
                  </fieldset>
                </div>
              ) : existingPartner ? (
                <div className="person-action-fields">
                  {personAction.type === 'relative' && renderParentsField(personAction.relationship)}
                  <p className="person-action-hint">
                    <PersonAvatar url={existingPartner.avatar_url} name={personName(existingPartner)} />
                    {' '}
                    {personName(existingPartner) || 'Unknown'}
                    {existingPartner.birth_date ? `, ${existingPartner.birth_date}` : ''}
                  </p>
                  <button type="button" className="person-action-cancel" onClick={() => setExistingPartner(null)}>
                    Enter a new person instead
                  </button>
                </div>
              ) : (
                <div className="person-action-fields">
                  {personAction.type === 'relative' && renderParentsField(personAction.relationship)}
                  <label>
                    First name
                    <input
                      type="text"
                      value={personForm.firstName}
                      onChange={(event) => setPersonForm((current) => ({
                        ...current,
                        firstName: event.target.value,
                      }))}
                      autoFocus
                    />
                  </label>
                  <label>
                    Last name
                    <input
                      type="text"
                      value={personForm.lastName}
                      onChange={(event) => setPersonForm((current) => ({
                        ...current,
                        lastName: event.target.value,
                      }))}
                    />
                  </label>
                  {(personAction.role === 'woman'
                    || personAction.partnerRole === 'woman'
                    || isWomanRelationship(personAction.relationship)) && (
                    <label>
                      Maiden name
                      <input
                        type="text"
                        value={personForm.maidenName}
                        onChange={(event) => setPersonForm((current) => ({
                          ...current,
                          maidenName: event.target.value,
                        }))}
                      />
                    </label>
                  )}
                  {renderPersonDateField('Birth date', 'birthDate')}
                  {renderPersonDateField('End date', 'endDate')}
                  {[...childRelationships, ...siblingRelationships].includes(personAction.relationship) && renderAdoptedField()}
                  <BaptismFields
                    value={{
                      baptismDate: personForm.baptismDate,
                      baptismPlace: personForm.baptismPlace,
                      godparents: personForm.godparents,
                    }}
                    onChange={(baptism) => setPersonForm((current) => ({ ...current, ...baptism }))}
                    isSaving={isSavingPersonAction}
                  />
                </div>
              )}
              {(isAddingAncestor || isAddingGrandchild || personAction.type === 'spouse' || (personAction.type === 'relative' && parentOptions?.length > 0))
                && !existingPartner && (
                <fieldset className="person-action-relationship">
                  <legend>Or choose an existing person</legend>
                  <input
                    type="search"
                    value={partnerSearch}
                    onChange={(event) => setPartnerSearch(event.target.value)}
                    placeholder="Search by name"
                    aria-label="Search existing people"
                  />
                  <div className="existing-parent-results" aria-label="Existing people">
                    {partnerResults.map((person) => (
                      <button type="button" key={person.id} onClick={() => setExistingPartner(person)}>
                        <PersonAvatar url={person.avatar_url} name={personName(person)} />
                        <span>
                          {personName(person) || 'Unknown'}
                          {person.birth_date ? `, ${person.birth_date}` : ''}
                        </span>
                      </button>
                    ))}
                    {partnerSearch.trim() && !partnerResults.length && (
                      <span>{isSearchingPeople ? 'Searching...' : 'No people found'}</span>
                    )}
                  </div>
                </fieldset>
              )}
              {personActionError && <p className="person-action-error">{personActionError}</p>}
              <div className="person-action-footer">
                <button type="button" onClick={closePersonActionModal} className="person-action-cancel">
                  Cancel
                </button>
                <button
                  type="submit"
                  className="person-action-save"
                  disabled={isSavingPersonAction || (personAction.type === 'relative' && parentOptions === null)}
                >
                  {isSavingPersonAction ? 'Saving...' : 'Save'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
      {isRelationModalOpen && selectedNode && (
        <div className="relation-modal-overlay" role="dialog" aria-modal="true">
          <div className="relation-modal" ref={relationModalRef}>
            <div className="relation-modal-header">
              <h3>Add relationship</h3>
              <button type="button" onClick={closeRelationModal} className="relation-modal-close">
                ✕
              </button>
            </div>
            <p className="relation-modal-subtitle">
              {relationTargets.find((option) => option.id === selectedNode.id)?.label.replace(/^—+ /, '') || 'Selected couple'}
            </p>
            <form className="relation-modal-form" onSubmit={handleRelationSubmit}>
              <label>
                Relationship type
                <select
                  value={relationshipType}
                  onChange={(event) => setRelationshipType(event.target.value)}
                >
                  <option value="child">Child</option>
                  <option value="parent">Parent</option>
                </select>
              </label>
              <label>
                Person in the couple
                <select
                  value={parentRole}
                  onChange={(event) => setParentRole(event.target.value)}
                >
                  <option value="man">Man side</option>
                  <option value="woman">Woman side</option>
                </select>
              </label>
              <label>
                Couple / person
                <FamilyTreeSelect
                  families={relationTargets.map((option) => ({
                    id: option.id,
                    name: option.label,
                    people: option.people,
                    disabled: option.id === selectedNode.id,
                  }))}
                  value={relationshipTargetId}
                  onChange={setRelationshipTargetId}
                  disabled={isCreatingNewRelation}
                  placeholder="Select a target"
                />
              </label>
              <label className="relation-modal-checkbox">
                <input
                  type="checkbox"
                  checked={isCreatingNewRelation}
                  onChange={(event) => {
                    setIsCreatingNewRelation(event.target.checked);
                    setRelationshipTargetId('');
                    setRelationError('');
                  }}
                />
                Create a new couple/person instead
              </label>
              {isCreatingNewRelation && (
                <div className="relation-modal-new">
                  <label>
                    Man first name
                    <input
                      type="text"
                      value={newManName}
                      onChange={(event) => setNewManName(event.target.value)}
                      placeholder="Enter man name"
                    />
                  </label>
                  <label>
                    Woman first name
                    <input
                      type="text"
                      value={newWomanName}
                      onChange={(event) => setNewWomanName(event.target.value)}
                      placeholder="Enter woman name"
                    />
                  </label>
                  <label>
                    Woman maiden name
                    <input
                      type="text"
                      value={newWomanMaidenName}
                      onChange={(event) => setNewWomanMaidenName(event.target.value)}
                      placeholder="Enter maiden name"
                    />
                  </label>
                </div>
              )}
              {relationError && <p className="relation-modal-error">{relationError}</p>}
              <div className="relation-modal-actions">
                <button type="button" onClick={closeRelationModal} className="relation-modal-secondary">
                  Cancel
                </button>
                <button type="submit" className="relation-modal-primary" disabled={isSavingPersonAction}>
                  {isSavingPersonAction ? 'Saving...' : 'Save relationship'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
      {cropRequest && (
        <AvatarCropModal source={cropRequest.file} onCancel={closeCropModal} onSave={handleCropSave} />
      )}
      {isImportModalOpen && <GedcomImportModal onClose={closeImportModal} onImported={handleGedcomImported} />}
      {isNewPersonModalOpen && (
        <NewPersonModal onClose={closeNewPersonModal} onCreated={handlePersonCreated} onImported={handlePeopleImported} />
      )}
      {isPhotoSearchOpen && (
        <PhotoSearchModal onClose={closePhotoSearch} onOpenPerson={handleOpenPersonTree} />
      )}
      {searchAncestor && (
        <DescendantSearchModal
          ancestorId={searchAncestor.person_id}
          ancestorName={searchAncestor.deleted ? 'Deleted person' : personName(searchAncestor) || 'Unknown'}
          onOpenPerson={handleOpenDescendant}
          onClose={() => setSearchAncestor(null)}
        />
      )}
      {isFaceComparisonOpen && <FaceComparisonModal onClose={closeFaceComparison} />}
      {documentsFamily && <FamilyDocumentsModal family={documentsFamily} onClose={() => setDocumentsFamily(null)} />}
      {pendingInstagramReview}
      {photoUpload}
      {activityFeed}
      {globalSearch}
      <div
        id="treeWrapper"
        ref={treeContainer}
        {...personPageShortcut}
        style={{
          width: '100%',
          height: '100vh',
          backgroundPosition: treeCanvasBackgroundPosition(translate),
        }}
      >
        <div className="tree-zoom-controls" aria-label="Zoom controls">
          <button
            type="button"
            className="tree-zoom-button"
            onClick={() => setTreeZoom((zoom) => Math.min(1000, zoom + 0.2))}
            aria-label="Zoom in"
          >
            ＋
          </button>
          <button
            type="button"
            className="tree-zoom-button"
            onClick={() => setTreeZoom((zoom) => Math.max(0.001, zoom - 0.2))}
            aria-label="Zoom out"
          >
            －
          </button>
          <button type="button" className="tree-zoom-button" onClick={centerTree} aria-label="Center tree">
            ◎
          </button>
        </div>
        <div className="tree-toolbar" ref={menuRef}>
          <button
            type="button"
            className="tree-toolbar-button"
            ref={settingsButtonRef}
            onClick={() => setIsMenuOpen((open) => !open)}
            aria-label="Settings"
            aria-haspopup="true"
            aria-expanded={isMenuOpen}
          >
            <svg
              viewBox="0 0 24 24"
              width="19"
              height="19"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
              aria-hidden="true"
            >
              <circle cx="12" cy="12" r="3" />
              <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z" />
            </svg>
          </button>
          {isMenuOpen && (
            <div className="tree-toolbar-menu">
              <button type="button" onClick={openNewPersonModal}>
                Add person
              </button>
              <button type="button" onClick={openActivityFeed}>
                Changes feed
              </button>
              <button type="button" onClick={openPhotoUpload}>
                Photos without a person
              </button>
              <a href={documentsPagePath}>Documents</a>
              <button type="button" onClick={openPhotoSearch}>
                Find person by Instagram link
              </button>
              <button type="button" onClick={openPendingInstagramReview}>
                Pending Instagram People
              </button>
              <button type="button" onClick={openFaceComparison}>
                Face comparison test
              </button>
              <button
                type="button"
                onClick={() => {
                  openImportModal();
                }}
              >
                Import from GEDCOM file
              </button>
              <button type="button" onClick={handleGedcomExport}>
                Export to GEDCOM file
              </button>
              <div className="tree-toolbar-menu-section">
                <span className="tree-toolbar-menu-label">Appearance</span>
                <ThemeToggle
                  className="theme-toggle--block"
                  value={themePreference}
                  onChange={chooseTheme}
                />
              </div>
              <button type="button" onClick={onSignOut}>
                Sign out
              </button>
            </div>
          )}
        </div>
        {isLoadingTree && <div className="tree-loading">Loading tree...</div>}
        {data.length > 0 && (
          <Tree
            data={treeData}
            orientation="vertical"
            renderCustomNodeElement={renderRectSvgNode}
            separation={{ siblings: 3, nonSiblings: 2 }}
            pathFunc={stepPath}
            pathClassFunc={({ source, target }) => {
              if (source.data.attributes?.partners) return 'tree-link--hidden';
              return source.data.attributes?.unknown_parent || target.data.attributes?.unknown_parent
                ? 'tree-link--unknown-parent' : '';
            }}
            translate={translate}
            zoom={treeZoom}
            scaleExtent={{ min: 0.001, max: 1000 }}
            onUpdate={({ zoom, translate: nextTranslate }) => {
              if (Number.isFinite(zoom) && Number.isFinite(nextTranslate?.x) && Number.isFinite(nextTranslate?.y)) {
                reportTreeView({ x: nextTranslate.x, zoom });
                setTreeZoom(zoom);
                setTranslate(nextTranslate);
              }
            }}
          />
        )}
      </div>
    </div>
  );
}

App.propTypes = {
  onSignOut: PropTypes.func.isRequired,
};

export default App
