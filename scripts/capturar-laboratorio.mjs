import { readFile } from 'node:fs/promises'
import { execFileSync, spawn } from 'node:child_process'
import { chromium } from 'playwright'

const project = 'UNISABANA-DeVops-JavierJimenez'
const lab = project.toLowerCase()
const monitoring = 'unisabana-monitoreo'
const output = '.local/evidencia'
const kubeconfig = ['--kubeconfig', '.local/kubeconfig']
const jenkins = 'http://127.0.0.1:8088'
const grafana = 'http://127.0.0.1:3000'
const executing = process.argv.includes('--en-ejecucion')

const password = async (name) => (await readFile('.local/' + name, 'utf8')).trim()
const build = await password('jenkins-build')
const buildUrl = jenkins + '/job/' + project + '/' + build
const browser = await chromium.launch()
let forward
try {
  const page = await browser.newPage({ viewport: { width: 1480, height: 1100 } })
  await page.goto(jenkins + '/login')
  await page.locator('input[name="j_username"]').fill('laboratorio')
  await page.locator('input[name="j_password"]').fill(await password('jenkins-admin'))
  await page.locator('button[type="submit"],input[type="submit"]').first().click()
  await page.goto(buildUrl + '/console')
  if (executing) {
    await page.getByText('Start of Pipeline', { exact: false }).first().waitFor()
    await page.screenshot({ path: output + '/jenkins-en-ejecucion.png' })
    const response = await page.request.get(buildUrl + '/api/json?tree=building')
    if (!response.ok() || !(await response.json()).building) {
      throw new Error('Jenkins terminó antes de confirmar la captura en ejecución.')
    }
  } else {
    await page.getByText('Finished: SUCCESS', { exact: false }).first().waitFor()
    await page.screenshot({ path: output + '/jenkins-ci-cd.png' })
    await page.goto(buildUrl + '/')
    await page.getByRole('link', { name: 'Console Output' }).waitFor()
    await page.screenshot({ path: output + '/jenkins-resultado.png' })

    const secret = execFileSync('kubectl', [
      ...kubeconfig, '-n', monitoring, 'get', 'secret', monitoring + '-grafana',
      '-o', 'jsonpath={.data.admin-password}',
    ], { encoding: 'utf8' })
    forward = spawn('kubectl', [
      ...kubeconfig, '-n', monitoring, 'port-forward', 'svc/' + monitoring + '-grafana', '3000:80',
    ], { stdio: 'ignore' })
    await page.goto(grafana + '/login')
    await page.locator('input[name="user"]').fill('admin')
    await page.locator('input[name="password"]').fill(Buffer.from(secret, 'base64').toString('utf8'))
    await page.getByRole('button', { name: 'Log in' }).click()
    await page.waitForURL((url) => url.pathname !== '/login')
    await page.goto(grafana + '/d/' + lab + '?kiosk&from=now-10m&to=now')
    await page.getByText('CPU por pod', { exact: true }).waitFor()
    await page.getByText('Memoria por pod', { exact: true }).waitFor()
    await page.getByText('Réplicas disponibles', { exact: true }).waitFor()
    await page.getByText(/api-[a-z0-9]+-[a-z0-9]+/).first().waitFor({ timeout: 90_000 })
    await page.screenshot({ path: output + '/grafana-dashboard.png' })
  }
} finally {
  await browser.close()
  forward?.kill()
}
