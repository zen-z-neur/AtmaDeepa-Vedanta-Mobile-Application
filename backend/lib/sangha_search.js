'use strict';

function searchTokens(text) {
  return [...new Set((text.toLowerCase().match(/[\p{L}\p{M}\p{N}]+/gu) || [])
    .map(word => [...word].slice(0, 64).join('')))];
}
function postSearchTokens(post) {
  return post.removed ? [] : searchTokens(
    `${post.title} ${post.body} ${post.nickname} ${post.verseReference} ${post.verseId}`);
}
module.exports = { searchTokens, postSearchTokens };
