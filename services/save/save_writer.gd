class_name SaveWriter
extends RefCounted
## Crash-safe profile write (BR-SAVE-03, PAT-RES-01):
##   1. write the new file to <path>.tmp (flush and close)
##   2. copy the current <path> to <path>.bak
##   3. rename <path>.tmp over <path> in one step
## A crash or failure at any point leaves <path> either the old or the new complete file.

const TMP_SUFFIX: String = ".tmp"
const BAK_SUFFIX: String = ".bak"


static func write(fs: SaveFs, path: String, bytes: PackedByteArray) -> Error:
	var tmp: String = path + TMP_SUFFIX
	var err: Error = fs.write(tmp, bytes)
	if err != OK:
		fs.remove(tmp)
		return err
	if fs.exists(path):
		err = fs.copy(path, path + BAK_SUFFIX)
		if err != OK:
			fs.remove(tmp)
			return err
	err = fs.rename(tmp, path)
	if err != OK:
		fs.remove(tmp)
	return err
