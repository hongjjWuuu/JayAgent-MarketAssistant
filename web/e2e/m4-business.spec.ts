import { expect, test, type Page } from "@playwright/test";

test.skip(process.env.E2E_M4 !== "true", "Requires the isolated M4 environment");

async function login(page: Page, username: string, heading: string) {
  await page.goto("/");
  await page.locator("#username").fill(username);
  await page.locator("#password").fill("demo1234");
  await page.locator("#kc-login").click();
  await expect(page.getByRole("heading", { name: heading })).toBeVisible({ timeout: 20_000 });
}

test("customer order request reaches the assigned agent with context", async ({ browser }) => {
  const marker = `M4-E2E-${Date.now()}`;
  const customerContext = await browser.newContext();
  const customer = await customerContext.newPage();
  await login(customer, "customer_001", "客户服务中心");
  await customer.getByRole("button", { name: "新建会话" }).click();
  await expect(customer.getByText("新会话已创建")).toBeVisible();
  await customer.getByPlaceholder("输入订单、物流或售后问题…")
    .fill(`请查询 order_1001 的物流状态。测试编号 ${marker}`);
  await customer.getByRole("button", { name: "发送" }).click();
  await expect(customer.locator(".message.assistant").first()).toBeVisible({ timeout: 30_000 });
  await customer.getByRole("button", { name: "转人工" }).click();
  await expect(customer.getByText("已进入人工客服队列")).toBeVisible();
  await customer.reload();
  await expect(customer.getByText(marker).first()).toBeVisible({ timeout: 20_000 });

  const agentContext = await browser.newContext();
  const agent = await agentContext.newPage();
  await login(agent, "agent_001", "人工客服工作台");
  await agent.getByRole("button", { name: "刷新" }).click();
  const queue = agent.locator(".queueItem");
  let found = false;
  for (let index = 0; index < await queue.count(); index++) {
    await queue.nth(index).click();
    if (await agent.locator(".agentContext").getByText(marker).count()) {
      found = true;
      break;
    }
  }
  expect(found, "The agent queue must contain this customer's handoff").toBe(true);
  await agent.getByRole("button", { name: "原子领取" }).click();
  await expect(agent.getByText("会话已原子领取")).toBeVisible();
  await agent.locator(".case textarea").fill(`已收到 ${marker}，正在核实。`);
  await agent.getByRole("button", { name: "发送人工回复" }).click();
  await expect(agent.getByText("人工回复已送达")).toBeVisible();
  await expect(customer.getByText(`已收到 ${marker}，正在核实。`)).toBeVisible({ timeout: 20_000 });
  await agent.getByRole("button", { name: "解决并关闭" }).click();
  await expect(agent.getByText("接管已解决并审计")).toBeVisible();
  await customerContext.close();
  await agentContext.close();
});
