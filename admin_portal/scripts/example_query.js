// Example Script: Check database status and count verses by scripture
console.log('--- AtmaDeepa Live Database Overview ---');

const scripturesSnap = await db.collection('scriptures').get();
console.log(`Total Scriptures registered: ${scripturesSnap.size}`);

for (const doc of scripturesSnap.docs) {
  const s = doc.data();
  const verseCountSnap = await db.collection('verses').where('scriptureId', '==', doc.id).count().get();
  console.log(` - ${s.titleEnglish} (${s.titleSanskrit}): ${verseCountSnap.data().count} verses`);
}

const releaseDoc = await db.collection('content_releases').doc('latest').get();
console.log('\nLatest Release:', releaseDoc.exists ? releaseDoc.data() : 'No release yet');

return { status: 'Database healthy and online' };
