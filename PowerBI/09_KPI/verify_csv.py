"""Đối chiếu độc lập trên bốn CSV gốc, không ghi vào DB hay PBIX. Python 3 + pandas."""
from pathlib import Path
import pandas as pd
root = Path(__file__).resolve().parents[2]
def read(name):
    return pd.read_csv(next((root / "Raw data").glob("* - " + name + ".csv")))
t, c, u, m = [read(n) for n in ["transactions_data","cards_data","users_data","mcc_codes"]]
t.date = pd.to_datetime(t.date, format="%m/%d/%y %H:%M")
for df, k in [(u,"yearly_income"),(u,"total_debt"),(c,"credit_limit")]:
    df[k] = df[k].str[1:].astype(int)
for df in [t,c,u]:
    assert df.id.notna().all() and df.id.is_unique
assert m.mcc_id.is_unique and t.mcc.isin(m.mcc_id).all()
assert t.client_id.isin(u.id).all() and c.client_id.isin(u.id).all()
assert t.card_id.map(c.set_index("id").client_id).eq(t.client_id).all()
assert t.amount.notna().all() and t.date.notna().all() and u.yearly_income.gt(0).all()
assert t.date.min().date().isoformat()=="2022-01-01" and t.date.max().date().isoformat()=="2024-10-31"
u["ratio"] = u.total_debt / u.yearly_income
u["score"] = pd.cut(u.credit_score,[0,579,669,739,799,850],labels=["Poor","Fair","Good","Very Good","Excellent"])
u["q"] = pd.qcut(u.ratio,4,labels=[1,2,3,4])
s = t[t.errors.isna() & (t.amount>0)]
pin = t[t.errors.str.contains(r"(?:^|,)\s*Bad PIN\s*(?:,|$)",na=False)]
vip = u[u.yearly_income>=u.yearly_income.quantile(.9)]
months = s[s.date>="2023-11-01"].groupby("client_id").date.apply(lambda x:x.dt.to_period("M").nunique())
states = t[t.merchant_state.str.fullmatch("[A-Z]{2}",na=False)&(t.merchant_state!="DC")]
multi = states.groupby(["client_id",states.date.dt.date]).merchant_state.nunique()
out = s[s.amount>s.groupby("mcc").amount.transform("quantile",q=.95)]
cc=c[c.card_type=="Credit"]
lim=cc.groupby("client_id").credit_limit.sum()
sp=s[(s.date>="2024-10-02")&s.card_id.isin(cc.id)].groupby("client_id").amount.sum()
x=u.set_index("id").join(lim).join(sp).dropna(subset=["credit_limit"])
def checks(g):
    valid=g[g.amount.gt(0)&g.credit_limit.gt(0)]
    return [len(g), g.amount.gt(0).sum(), g.credit_limit.eq(0).sum(), len(valid), (valid.amount/valid.credit_limit).median()]
print(pd.crosstab(u.score,u.q))
for name, group in list(x.groupby("score",observed=True))+[("All",x)]:
    print(name, *checks(group))
values = {
"Customers":len(u), "Cards":len(c), "Attempts":len(t), "Customers With Logs":t.client_id.nunique(),
"Cards With Logs":t.card_id.nunique(),"Gross Spending":s.amount.sum(),"Net Spending":t[t.errors.isna()].amount.sum(),
"Refund Amount":-t[t.errors.isna() & t.amount.lt(0)].amount.sum(),
"Purchase Transactions":len(s),"Spending Customers":s.client_id.nunique(),"ATV":s.amount.mean(),
"Average Annual Income":u.yearly_income.mean(),"Frequency":len(s)/s.client_id.nunique(),
"Spending per Customer":s.amount.sum()/s.client_id.nunique(),"High Income Profiles":len(vip),
"Potential VIP":months.reindex(vip.id).ge(9).sum(),"Cards Without Logs":len(c)-t.card_id.nunique(),
"Card Coverage":t.card_id.nunique()/len(c),"Error Attempts":t.errors.notna().sum(),
"Error Rate":t.errors.notna().mean(),"Bad PIN Attempts":len(pin),"PIN Customers":pin.client_id.nunique(),
"PIN per 1000":len(pin)*1000/len(t),"Median Credit Score":u.credit_score.median(),
"Median Debt Ratio":u.ratio.median(),"Review Customers":((u.credit_score<670)&(u.q==4)).sum(),
"Multi State Alerts":multi.ge(3).sum(),"Outlier Transactions":len(out),"Outlier Spending":out.amount.sum(),
"Credit Limit Recorded":lim.sum(),"Gross ex Transfer":s[s.mcc!=4829].amount.sum(),
"Credit Spend 30D":sp.sum(),"Income P90":u.yearly_income.quantile(.9),"Debt P75":u.ratio.quantile(.75)
}
values.update(zip(["Credit Holders","Credit Spenders 30D","Zero Limit Holders","Eligible Credit 30D","Median Credit Ratio 30D"],checks(x)))
for k,val in values.items():
    print(k,round(float(val),10))
assert len(vip)==200 and len(t)==157224 and len(s)==146292
assert round(s.amount.sum(),2)==7533887.55 and (t.errors.notna().sum(),len(pin),len(out))==(2738,395,7314)
assert checks(x)[:4]==[1313,181,12,179] and values["Potential VIP"]==23
assert values["Review Customers"]==136 and values["Multi State Alerts"]==32
