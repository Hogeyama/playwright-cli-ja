// 各段落の描画に実際に使われたフォントの一覧を返す。
async page => {
  const cdp = await page.context().newCDPSession(page);
  await cdp.send('DOM.enable');
  await cdp.send('CSS.enable');
  const { root } = await cdp.send('DOM.getDocument');
  const result = {};
  for (const id of await page.$$eval('p', ps => ps.map(p => p.id))) {
    const { nodeId } = await cdp.send('DOM.querySelector', { nodeId: root.nodeId, selector: '#' + id });
    const { fonts } = await cdp.send('CSS.getPlatformFontsForNode', { nodeId });
    result[id] = fonts.map(f => f.familyName).sort();
  }
  return result;
}
