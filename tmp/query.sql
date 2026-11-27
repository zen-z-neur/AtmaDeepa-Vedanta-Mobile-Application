SELECT chapterNumber, titleEnglish, verseCount FROM chapters WHERE scriptureId='brahma_sutras' ORDER BY chapterNumber;
SELECT scriptureId, count(*) FROM verses WHERE scriptureId='brahma_sutras';
SELECT count(*) FROM verses;
