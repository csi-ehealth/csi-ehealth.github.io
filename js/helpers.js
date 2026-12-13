import PocketBase from 'https://cdn.jsdelivr.net/npm/pocketbase@0.21.5/+esm';

// Qual CMS usar, conforme de onde o site foi aberto:
// - make local (porta 8000): CMS local
// - GitHub Pages: CMS de produção
// - servido pelo próprio PocketBase (pb_public no servidor ou via tunnel): o mesmo endereço do site
const { hostname, port, origin } = window.location;
const isLocalDev = ['localhost', '127.0.0.1'].includes(hostname) && port === '8000';
const isGithubPages = hostname.endsWith('github.io');
const cmsUrl = isLocalDev ? 'http://127.0.0.1:8090'
  : isGithubPages ? 'https://ehealth-uff.duckdns.org/'
  : origin;
export const pb = new PocketBase(cmsUrl);

const defaultLoadCMSDataOnHtml = (records) => {
  const contentDiv = document.getElementById('content');
    
  contentDiv.innerHTML = '';

  records.forEach(record => {
    const title = record.title ? `<h1>${record.title}</h1>` : undefined;
    const memberHTML = `${title || ''} <p>${record.text}</p>`;
    contentDiv.innerHTML += memberHTML;
  });

}


export async function loadCMSData(pbFilters = {type: "", filter: "", sort: "created"}, loadCMSDataOnHtml = defaultLoadCMSDataOnHtml) {
  try {
    let params = {}
    const collection = pbFilters.type || ''

    if (pbFilters) {
      params = {...pbFilters}
    }

    params.filter = ""
    const records = await pb.collection(collection).getFullList(params);

    loadCMSDataOnHtml(records);
    
  } catch (error) {
    console.error('Erro ao carregar membros:', error);
    document.getElementById('content').innerHTML = '<p>Erro ao carregar os membros. Por favor, tente novamente mais tarde.</p>';
  }
}


