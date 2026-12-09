(()=>[...document.querySelectorAll("select")].map(s=>[...s.options].map(o=>(o.selected?"*":"")+o.text).join(",")))()
