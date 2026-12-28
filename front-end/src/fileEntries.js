const pathSeparator = '/';
const hiddenName = /(?:^|\/)\./;
const pathOrder = new Intl.Collator(undefined, { numeric: true });

const fileEntry = (file, path) => ({ file, path: path.normalize('NFC') });

const fileKey = ({ file, path }) => [path, file.size, file.lastModified].join(pathSeparator);

const readFolder = async (folder) => {
  const reader = folder.createReader();
  const readBatch = () => new Promise((resolve, reject) => reader.readEntries(resolve, reject));
  const children = [];
  for (let batch = await readBatch(); batch.length; batch = await readBatch()) children.push(...batch);
  return children;
};

const readEntry = async (entry, parentPath = '') => {
  const path = parentPath + entry.name;
  if (entry.isFile) return [fileEntry(await new Promise((resolve, reject) => entry.file(resolve, reject)), path)];

  const found = [];
  for (const child of await readFolder(entry)) found.push(...await readEntry(child, path + pathSeparator));
  return found;
};

export const pickedFiles = (files) => [...files].map((file) => fileEntry(file, file.webkitRelativePath || file.name));

const readItem = (item) => {
  const entry = item.webkitGetAsEntry();
  return entry ? readEntry(entry) : pickedFiles([item.getAsFile()].filter(Boolean));
};

export const transferredFiles = async ({ items }) => (await Promise.all([...items].map(readItem))).flat();

export const mergeFiles = (current, added) => {
  const visible = [...current, ...added].filter(({ path }) => !hiddenName.test(path));
  return [...new Map(visible.map((entry) => [fileKey(entry), entry])).values()]
    .sort((first, second) => pathOrder.compare(first.path, second.path));
};

export const folderPath = ({ path }) => path.split(pathSeparator).slice(0, -1).filter(Boolean).join(pathSeparator);

export const folderName = (entries) => entries.map(folderPath).find(Boolean)?.split(pathSeparator)[0];
